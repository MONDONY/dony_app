import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/feature_flags_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/features/auth/bloc/active_role_cubit.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/bloc/city_search_event.dart';
import 'package:dony/features/city/bloc/city_search_state.dart';
import 'package:dony/features/city/data/city_repository.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/corridor_alerts/bloc/corridor_alert_form_cubit.dart';
import 'package:dony/features/corridor_alerts/data/corridor_alert_repository.dart';
import 'package:dony/features/corridor_alerts/data/models/alert_direction.dart';
import 'package:dony/features/corridor_alerts/data/models/corridor_alert_model.dart';
import 'package:dony/features/favorites/bloc/favorite_ids_cubit.dart';
import 'package:dony/features/home/bloc/composer_quick_search_cubit.dart';
import 'package:dony/features/home/bloc/home_experience_cubit.dart';
import 'package:dony/features/home/bloc/home_route_cubit.dart';
import 'package:dony/features/home/bloc/search_composer_bloc.dart';
import 'package:dony/features/home/data/home_route_repository.dart';
import 'package:dony/features/home/data/people_search_repository.dart';
import 'package:dony/features/home/data/search_recents_store.dart';
import 'package:dony/features/home/domain/home_route.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/home_entry_screen.dart';
import 'package:dony/features/home/presentation/home_hub_screen.dart';
import 'package:dony/features/home/presentation/screens/search_composer_screen.dart';
import 'package:dony/features/home/presentation/widgets/home_hub_services.dart';
import 'package:dony/features/home/presentation/widgets/home_route_row.dart';
import 'package:dony/features/home/presentation/widgets/home_route_section.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_negotiation_list_bloc.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/matching/bloc/traveler_bids_bloc.dart';
import 'package:dony/features/matching/bloc/traveler_bids_event.dart';
import 'package:dony/features/matching/bloc/traveler_bids_state.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/announcement_search_page.dart';
import 'package:dony/features/matching/data/models/series_date_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/features/notifications/bloc/notification_bloc.dart';
import 'package:dony/features/notifications/bloc/notification_event.dart';
import 'package:dony/features/notifications/bloc/notification_state.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_search_bloc.dart';
import 'package:dony/features/package_request/data/models/package_request_search_item.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:dony/features/package_request/presentation/widgets/package_request_list_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/mock_recent_city_store.dart';
import '../../matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;

class _MockAnalytics extends Mock implements AnalyticsService {}

class _StubProbe implements FirebaseSessionProbe {
  const _StubProbe(this.hasRealSession);
  @override
  final bool hasRealSession;
  @override
  bool get hasSession => true;
  @override
  bool get isAnonymous => !hasRealSession;
}

class _MockAnnouncementBloc
    extends MockBloc<AnnouncementEvent, AnnouncementState>
    implements AnnouncementBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class _MockRole extends MockCubit<ActiveRole> implements ActiveRoleCubit {}

class _MockNotif extends MockBloc<NotificationEvent, NotificationState>
    implements NotificationBloc {}

class _MockFav extends MockCubit<FavoriteIdsState>
    implements FavoriteIdsCubit {}

class _MockPrSearch
    extends MockBloc<PackageRequestSearchEvent, PackageRequestSearchState>
    implements PackageRequestSearchBloc {}

class _MockTravelerBids extends MockBloc<TravelerBidsEvent, TravelerBidsState>
    implements TravelerBidsBloc {}

class _MockNegotiations
    extends MockBloc<NegotiationListEvent, NegotiationListState>
    implements NegotiationListBloc {}

class _MockBidNegotiations
    extends MockBloc<BidNegotiationListEvent, BidNegotiationListState>
    implements BidNegotiationListBloc {}

class _MockExperience extends MockCubit<HomeExperience>
    implements HomeExperienceCubit {}

class _MockRoutes extends Mock implements HomeRouteRepository {}

class _MockTripRepo extends Mock implements AnnouncementRepository {}

class _MockRequestRepo extends Mock implements PackageRequestRepository {}

class _MockFlags extends Mock implements FeatureFlagsService {}

class _MockAlertRepo extends Mock implements CorridorAlertRepository {}

class _MockCitySearch extends MockBloc<CitySearchEvent, CitySearchState>
    implements CitySearchBloc {}

class _MockCityRepo extends Mock implements CityRepository {}

class _MockPeople extends Mock implements PeopleSearchRepository {}

class _FakeCategories implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

/// Demandes reçues à traiter sans construire de vraies offres.
class _PendingBids extends Fake implements TravelerBidsLoaded {
  _PendingBids(this.pendingCount);
  @override
  final int pendingCount;
}

class _FakeAnnouncementEvent extends Fake implements AnnouncementEvent {}

const _signedIn = AuthAuthenticated(
  UserModel(
    id: 'me',
    phoneNumber: '+33600000000',
    firstName: 'Awa',
    lastName: 'K',
    roles: ['ROLE_SENDER'],
    kycStatus: 'VERIFIED',
    status: 'ACTIVE',
  ),
);

AnnouncementModel _trip(
  String id, {
  String travelerId = 'other',
  String from = 'Paris',
  String to = 'Dakar',
  int? uniqueViewerCount,
  double availableKg = 10,
  String? capacityUnit,
  List<SeriesDateModel> otherDates = const [],
}) => AnnouncementModel(
  id: id,
  travelerId: travelerId,
  uniqueViewerCount: uniqueViewerCount,
  departureCity: from,
  arrivalCity: to,
  departureDate: DateTime(2026, 12, 20),
  availableKg: availableKg,
  totalKg: 23,
  capacityUnit: capacityUnit,
  otherDates: otherDates,
  pricePerKg: 7,
  status: 'ACTIVE',
  createdAt: DateTime(2026, 12),
  updatedAt: DateTime(2026, 12),
);

const _parisDakar = HomeRoute(
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  source: HomeRouteSource.request,
);

const _lyonBamako = HomeRoute(
  departureCity: 'Lyon',
  arrivalCity: 'Bamako',
  source: HomeRouteSource.alert,
);

PackageRequestSearchItem _request(String id) => PackageRequestSearchItem(
  id: id,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  desiredDate: DateTime(2026, 12, 20),
  dateToleranceDays: 2,
  weightKg: 5,
  parcelSize: ParcelSize.medium,
  categories: const ['Vêtements'],
  sender: const SenderPublicProfile(
    id: 'other',
    displayName: 'Fatou',
    averageRating: 4.8,
    totalRatings: 3,
    kycVerified: true,
  ),
);

void main() {
  late _MockAnalytics analytics;
  late _MockAnnouncementBloc announcements;
  late _MockPrSearch prSearch;
  late _MockTravelerBids travelerBids;
  late List<String> pushed;
  late List<Object?> pushedExtras;
  late GoRouter router;
  late _MockRoutes routes;
  late _MockTripRepo tripRepo;
  late _MockRequestRepo requestRepo;
  late _MockFlags flags;
  late StreamController<void> flagsReloaded;

  /// Heure de la section « route ».
  late DateTime now;

  /// Résultat de la recherche validée par « search » ; ou l'écran de recherche
  /// à montrer à la place du faux.
  late HomeSearchFilters searched;
  Widget Function(SearchMode mode)? composer;

  setUpAll(() {
    registerFallbackValue(_FakeAnnouncementEvent());
    registerFallbackValue(const SearchFiltersChanged());
    registerFallbackValue(const TravelerBidsRequested());
    registerFallbackValue(SearchMode.trips);
    registerFallbackValue(_parisDakar);
    registerFallbackValue(
      const CorridorAlertDraft(departureCity: 'a', arrivalCity: 'b'),
    );
    registerCityFallbackValues();
  });

  setUp(() {
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    getIt.registerSingleton<AnalyticsService>(analytics);
    getIt.registerSingleton<FirebaseSessionProbe>(const _StubProbe(true));

    prSearch = _MockPrSearch();
    whenListen(
      prSearch,
      const Stream<PackageRequestSearchState>.empty(),
      initialState: const PackageRequestSearchState(),
    );
    getIt.registerFactory<PackageRequestSearchBloc>(() => prSearch);

    travelerBids = _MockTravelerBids();
    final negotiations = _MockNegotiations();
    final bidNegotiations = _MockBidNegotiations();
    whenListen(
      negotiations,
      const Stream<NegotiationListState>.empty(),
      initialState: NegotiationListState(),
    );
    whenListen(
      bidNegotiations,
      const Stream<BidNegotiationListState>.empty(),
      initialState: const BidNegotiationListState(),
    );
    getIt
      ..registerSingleton<TravelerBidsBloc>(travelerBids)
      ..registerSingleton<NegotiationListBloc>(negotiations)
      ..registerSingleton<BidNegotiationListBloc>(bidNegotiations);

    // Section « route » : cachée tant qu'un test n'allume pas l'interrupteur.
    routes = _MockRoutes();
    tripRepo = _MockTripRepo();
    requestRepo = _MockRequestRepo();
    flags = _MockFlags();
    flagsReloaded = StreamController<void>.broadcast();
    now = DateTime(2026, 12, 29, 12);
    searched = const HomeSearchFilters().copyWith(urgentOnly: true);
    composer = null;
    when(() => flags.reloaded).thenAnswer((_) => flagsReloaded.stream);
    when(
      () => flags.enabled(any(), onLate: any(named: 'onLate')),
    ).thenAnswer((_) async => false);
    getIt
      ..registerSingleton<FeatureFlagsService>(flags)
      ..registerFactory<HomeRouteCubit>(
        () => HomeRouteCubit(
          routes: routes,
          announcements: tripRepo,
          requests: requestRepo,
          flags: flags,
          now: () => now,
        ),
      );

    announcements = _MockAnnouncementBloc();
    pushed = [];
    pushedExtras = [];
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    await getIt.reset();
    await flagsReloaded.close();
  });

  Future<void> pump(
    WidgetTester tester, {
    AnnouncementState? trips,
    TravelerBidsState travelerState = const TravelerBidsInitial(),
    Widget screen = const HomeHubScreen(),
    AuthState authState = _signedIn,
    Stream<AuthState> authStates = const Stream<AuthState>.empty(),
    ValueListenable<Locale>? locale,
    double width = 400,
    bool tabs = false,
  }) async {
    whenListen(
      announcements,
      const Stream<AnnouncementState>.empty(),
      initialState:
          trips ?? AnnouncementSearchLoaded([_trip('a1'), _trip('a2')]),
    );
    whenListen(
      travelerBids,
      const Stream<TravelerBidsState>.empty(),
      initialState: travelerState,
    );
    final auth = _MockAuthBloc();
    whenListen(auth, authStates, initialState: authState);
    final role = _MockRole();
    whenListen(
      role,
      const Stream<ActiveRole>.empty(),
      initialState: ActiveRole.sender,
    );
    final notif = _MockNotif();
    whenListen(
      notif,
      const Stream<NotificationState>.empty(),
      initialState: const NotificationInitial(),
    );
    final bids = _MockBidBloc();
    whenListen(
      bids,
      const Stream<BidState>.empty(),
      initialState: BidInitial(),
    );
    final fav = _MockFav();
    whenListen(
      fav,
      const Stream<FavoriteIdsState>.empty(),
      initialState: const FavoriteIdsState({}, {}),
    );
    when(() => fav.count).thenReturn(0);
    when(() => fav.isTripFav(any())).thenReturn(false);

    Widget stub(BuildContext _, GoRouterState state) {
      pushed.add(state.uri.toString());
      pushedExtras.add(state.extra);
      return Text('route:${state.uri}');
    }

    final home = GoRoute(
      path: '/',
      builder: (_, _) => MultiBlocProvider(
        providers: [
          BlocProvider<AnnouncementBloc>.value(value: announcements),
          BlocProvider<AuthBloc>.value(value: auth),
          BlocProvider<ActiveRoleCubit>.value(value: role),
          BlocProvider<NotificationBloc>.value(value: notif),
          BlocProvider<BidBloc>.value(value: bids),
          BlocProvider<FavoriteIdsCubit>.value(value: fav),
        ],
        child: screen,
      ),
      // Sous la barre d'onglets, la liste s'ouvre dans l'onglet.
      routes: [if (tabs) GoRoute(path: 'home/recherche', builder: stub)],
    );
    router = GoRouter(
      initialLocation: '/',
      routes: [
        if (tabs)
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) => shell,
            branches: [
              StatefulShellBranch(routes: [home]),
              StatefulShellBranch(
                routes: [GoRoute(path: '/activites', builder: stub)],
              ),
            ],
          )
        else
          home,
        GoRoute(
          path: '/recherche/composer',
          builder: (context, state) {
            pushed.add(state.uri.toString());
            if (composer case final build?) {
              return build((state.extra! as Map)['mode'] as SearchMode);
            }
            return Scaffold(
              body: Column(
                children: [
                  TextButton(
                    key: const Key('stub-search'),
                    onPressed: () => context.pop(searched),
                    child: const Text('search'),
                  ),
                  TextButton(
                    key: const Key('stub-close'),
                    onPressed: () => context.pop(),
                    child: const Text('close'),
                  ),
                ],
              ),
            );
          },
        ),
        for (final path in [
          if (!tabs) '/home/recherche',
          '/demandes',
          '/negotiations',
          '/profile/referral',
          '/parcels/send-intro',
          '/shopping',
          '/announcements/:id/trip',
          '/package-requests/:id/public',
        ])
          GoRoute(path: path, builder: stub),
      ],
    );
    await tester.binding.setSurfaceSize(Size(width, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ValueListenableBuilder<Locale>(
        valueListenable: locale ?? ValueNotifier(const Locale('fr')),
        builder: (_, locale, _) => MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('fr'), Locale('en')],
          locale: locale,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('sans action à faire : pas de « En ce moment », services et '
      'voyageurs visibles', (tester) async {
    await pump(tester);

    expect(find.byKey(const Key('home-hub-actions')), findsNothing);
    expect(find.text('Nos services'), findsOneWidget);
    expect(find.byKey(const Key('hub-service-send_parcel')), findsOneWidget);
    expect(find.text('Voyageurs disponibles'), findsOneWidget);
    expect(find.byType(TravelerCard), findsNWidgets(2));
    expect(find.text('Voir les 2 voyageurs'), findsOneWidget);
    verify(() => announcements.add(any())).called(1);
  });

  testWidgets('demandes reçues à traiter : « En ce moment » en tête, '
      'le bouton ouvre les demandes', (tester) async {
    await pump(tester, travelerState: _PendingBids(2));

    expect(find.byKey(const Key('home-hub-actions')), findsOneWidget);
    expect(find.text('2 demandes reçues'), findsOneWidget);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.homeHubActionsShown,
        properties: {
          'count': 2,
          'requests': 2,
          'negotiations': 0,
          'experience': 'test',
        },
      ),
    ).called(1);

    await tester.tap(find.text('Voir'));
    await tester.pumpAndSettle();

    expect(pushed, ['/demandes']);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.homeHubActionTapped,
        properties: {'action': 'requests', 'count': 2, 'experience': 'test'},
      ),
    ).called(1);
  });

  testWidgets('carte du carrousel à plusieurs départs : bandeau, puis la '
      'feuille des départs au toucher', (tester) async {
    final serie = AnnouncementModel(
      id: 's1',
      travelerId: 'other',
      departureCity: 'Lyon',
      arrivalCity: 'Dakar',
      departureDate: DateTime(2026, 12, 14),
      availableKg: 8,
      totalKg: 20,
      pricePerKg: 17,
      status: 'ACTIVE',
      createdAt: DateTime(2026, 12),
      updatedAt: DateTime(2026, 12),
      otherDates: [
        SeriesDateModel(
          announcementId: 's2',
          departureDate: DateTime(2026, 12, 16),
        ),
      ],
    );
    await pump(tester, trips: AnnouncementSearchLoaded([serie]));

    expect(find.byKey(const Key('series-banner')), findsOneWidget);

    await tester.tap(find.byKey(const Key('series-banner')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('series-departures-list')), findsOneWidget);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.homeSeriesDatesOpened,
        properties: {
          'count': 1,
          'source': 'hub_card',
          'mode': 'trips',
          'experience': 'test',
        },
      ),
    ).called(1);
    verifyNever(
      () => analytics.logEvent(
        AnalyticsEvents.homeHubCardOpened,
        properties: any(named: 'properties'),
      ),
    );
  });

  VerificationResult verifyCardOpened(String mode, int position) => verify(
    () => analytics.logEvent(
      AnalyticsEvents.homeHubCardOpened,
      properties: {'mode': mode, 'position': position, 'experience': 'test'},
    ),
  );

  /// Touche le haut d'une carte, loin de ses boutons.
  Future<void> tapCard(WidgetTester tester, Finder card) async {
    await tester.tapAt(tester.getTopLeft(card) + const Offset(40, 24));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('toucher la 2e carte trajet : home_hub_card_opened, position 1', (
    tester,
  ) async {
    await pump(
      tester,
      width: 800,
      trips: AnnouncementSearchLoaded([
        _trip('a1'),
        _trip('a2', travelerId: 'me'),
      ]),
    );

    await tapCard(tester, find.byType(TravelerCard).at(1));

    expect(pushed, ['/announcements/a2/trip']);
    verifyCardOpened('trips', 1).called(1);
  });

  testWidgets('toucher une carte à plusieurs départs : mesurée aussi, la '
      'feuille des départs s ouvre', (tester) async {
    await pump(
      tester,
      width: 800,
      trips: AnnouncementSearchLoaded([
        _trip('a1'),
        _trip(
          's1',
          otherDates: [
            SeriesDateModel(
              announcementId: 's2',
              departureDate: DateTime(2026, 12, 22),
            ),
          ],
        ),
      ]),
    );

    await tapCard(tester, find.byType(TravelerCard).at(1));

    expect(find.byKey(const Key('series-departures-list')), findsOneWidget);
    verifyCardOpened('trips', 1).called(1);
  });

  void givenParcels(int count) {
    whenListen(
      prSearch,
      const Stream<PackageRequestSearchState>.empty(),
      initialState: PackageRequestSearchState(
        status: SearchStatus.loaded,
        results: [for (var i = 0; i < count; i++) _request('p$i')],
      ),
    );
  }

  testWidgets('toucher la 2e carte colis : home_hub_card_opened, position 1', (
    tester,
  ) async {
    givenParcels(2);
    await pump(tester, width: 800);
    await tester.tap(find.text('Je voyage'));
    await tester.pump(const Duration(seconds: 2));

    await tapCard(tester, find.byType(PackageRequestListCard).at(1));

    verifyCardOpened('parcels', 1).called(1);
  });

  VerificationResult verifySwiped(String mode) => verify(
    () => analytics.logEvent(
      AnalyticsEvents.homeHubCarouselSwiped,
      properties: {'mode': mode, 'experience': 'test'},
    ),
  );

  void verifyNeverSwiped() => verifyNever(
    () => analytics.logEvent(
      AnalyticsEvents.homeHubCarouselSwiped,
      properties: any(named: 'properties'),
    ),
  );

  Future<void> swipeCarousel(WidgetTester tester, double dx) async {
    await tester.drag(
      find.byKey(const Key('home-hub-carousel')),
      Offset(dx, 0),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  ScrollPosition positionOf(WidgetTester tester, String key) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(Key(key)),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;

  testWidgets('glisser le carrousel : un seul home_hub_carousel_swiped par '
      'mode', (tester) async {
    givenParcels(3);
    await pump(tester);

    await swipeCarousel(tester, -200);
    await swipeCarousel(tester, -100);
    verifySwiped('trips').called(1);

    await tester.tap(find.text('Je voyage'));
    await tester.pump(const Duration(seconds: 2));
    await swipeCarousel(tester, -200);
    verifySwiped('parcels').called(1);
  });

  testWidgets('défilement de la liste verticale ou défilement programmé du '
      'carrousel : rien n est mesuré', (tester) async {
    await pump(tester);
    await tester.binding.setSurfaceSize(const Size(400, 700));
    await tester.pump(const Duration(seconds: 1));

    await tester.drag(
      find.byKey(const Key('home-hub-carousel')),
      const Offset(0, -200),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(positionOf(tester, 'home-hub-list').pixels, greaterThan(0));

    final carousel = positionOf(tester, 'home-hub-carousel');
    unawaited(
      carousel.animateTo(
        150,
        duration: const Duration(milliseconds: 200),
        curve: Curves.linear,
      ),
    );
    await tester.pumpAndSettle();
    expect(carousel.pixels, 150);

    verifyNeverSwiped();
  });

  testWidgets(
    'rebond iOS en butée : le carrousel n a pas défilé, rien n est mesuré',
    (tester) async {
      await pump(tester);

      await swipeCarousel(tester, 200);

      verifyNeverSwiped();
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('carrousel : cartes de même taille, sans objets acceptés, '
      'actions en icônes seules', (tester) async {
    final serie = AnnouncementModel(
      id: 's1',
      travelerId: 'other',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      departureDate: DateTime(2026, 12, 20),
      availableKg: 10,
      totalKg: 20,
      pricePerKg: 7,
      status: 'ACTIVE',
      createdAt: DateTime(2026, 12),
      updatedAt: DateTime(2026, 12),
      acceptedContentTypes: const ['Pagne', 'Épices'],
      otherDates: [
        SeriesDateModel(
          announcementId: 's2',
          departureDate: DateTime(2026, 12, 22),
        ),
      ],
    );
    await pump(tester, trips: AnnouncementSearchLoaded([serie, _trip('a2')]));

    final cards = find.byType(TravelerCard);
    expect(cards, findsNWidgets(2));
    // La carte à plusieurs départs porte un bandeau en plus : la rangée
    // donne pourtant la même hauteur aux deux.
    expect(tester.getSize(cards.at(0)), tester.getSize(cards.at(1)));
    // Icônes de la ligne d'actions alignées d'une carte à l'autre.
    final actions = find.byKey(const Key('trip-card-actions'));
    expect(
      tester.getTopLeft(actions.at(0)).dy,
      tester.getTopLeft(actions.at(1)).dy,
    );
    expect(find.text('Pagne'), findsNothing);
    expect(find.text("J'aime"), findsNothing);
  });

  testWidgets('compte connu après les trajets : « Votre trajet » apparaît et '
      'la rangée grandit, sans carte coupée', (tester) async {
    final authStates = StreamController<AuthState>();
    addTearDown(authStates.close);
    await pump(
      tester,
      trips: AnnouncementSearchLoaded([
        // Le nombre de vues, réservé au voyageur, arrive avec l'étiquette :
        // la ligne des repères passe sur une rangée de plus.
        _trip('a1', travelerId: 'me', uniqueViewerCount: 12),
        _trip('a2'),
      ]),
      authState: const AuthInitial(),
      authStates: authStates.stream,
    );
    final cards = find.byType(TravelerCard);
    final before = tester.getSize(cards.at(0)).height;
    expect(find.text('Votre trajet'), findsNothing);

    authStates.add(_signedIn);
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Votre trajet'), findsOneWidget);
    expect(tester.getSize(cards.at(0)).height, greaterThan(before));
    expect(tester.getSize(cards.at(0)), tester.getSize(cards.at(1)));
    // Cœur et partage restent dans la carte, alignés d'une carte à l'autre.
    final actions = find.byKey(const Key('trip-card-actions'));
    expect(
      tester.getBottomLeft(actions.at(0)).dy,
      lessThanOrEqualTo(tester.getBottomLeft(cards.at(0)).dy),
    );
    // À un demi-pixel près : la bordure de son propre trajet est plus épaisse.
    expect(
      tester.getTopLeft(actions.at(0)).dy,
      closeTo(tester.getTopLeft(actions.at(1)).dy, 1),
    );
  });

  testWidgets('« Nos services » : toutes les tuiles ont la même hauteur', (
    tester,
  ) async {
    await pump(tester);

    final tiles = find.byType(HubServiceTile);
    final heights = {
      for (var i = 0; i < tiles.evaluate().length; i++)
        tester.getSize(tiles.at(i)).height,
    };
    expect(heights, hasLength(1));
  });

  testWidgets('« Voir les N voyageurs » ouvre la recherche complète', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('home-hub-see-all')));
    await tester.pumpAndSettle();

    expect(pushed, ['/home/recherche']);
  });

  testWidgets('la barre de recherche ouvre directement l écran de '
      'recherche ; fermé sans rechercher, on reste sur l accueil', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('home-hub-search')));
    await tester.pumpAndSettle();
    expect(pushed, ['/recherche/composer']);

    await tester.tap(find.byKey(const Key('stub-close')));
    await tester.pumpAndSettle();

    expect(pushed, ['/recherche/composer']);
    expect(find.byKey(const Key('home-hub-search')), findsOneWidget);
  });

  testWidgets('recherche validée : la liste s ouvre déjà filtrée, '
      'search_submitted mesuré', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('home-hub-search')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stub-search')));
    await tester.pumpAndSettle();

    expect(pushed, ['/recherche/composer', '/home/recherche']);
    expect(pushedExtras.last, isA<HomeSearchFilters>());
    expect((pushedExtras.last! as HomeSearchFilters).urgentOnly, isTrue);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.searchSubmitted,
        properties: {
          'mode': 'trips',
          'filter_count': 1,
          'source': 'home_hub',
          'experience': 'test',
        },
      ),
    ).called(1);
  });

  testWidgets('« Je voyage » charge les colis à transporter', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Je voyage'));
    await tester.pump();

    expect(find.text('Colis à transporter'), findsOneWidget);
    expect(find.byKey(const Key('hub-service-scan')), findsOneWidget);
    verify(() => prSearch.add(const SearchFiltersChanged())).called(1);

    // La barre ouvre la recherche, puis la liste des colis filtrée.
    await tester.tap(find.byKey(const Key('home-hub-search')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('stub-search')));
    await tester.pumpAndSettle();
    expect(pushed, ['/recherche/composer', '/home/recherche?mode=parcels']);
  });

  testWidgets('aucun voyageur : message, pas de bouton « Voir les… »', (
    tester,
  ) async {
    await pump(tester, trips: AnnouncementSearchLoaded(const []));

    expect(find.text('Aucun voyageur pour le moment'), findsOneWidget);
    expect(find.byKey(const Key('home-hub-see-all')), findsNothing);
  });

  testWidgets('Shopping annonce « Bientôt » sans rien ouvrir', (tester) async {
    await pump(tester);
    final tile = find.byKey(const Key('hub-service-shopping'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();

    await tester.tap(tile);
    await tester.pump();

    expect(find.text('Bientôt disponible sur Yadony'), findsOneWidget);
    expect(pushed, isEmpty);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.homeHubServiceTapped,
        properties: {
          'service': 'shopping',
          'source': 'row',
          'soon': true,
          'mode': 'trips',
          'experience': 'test',
        },
      ),
    ).called(1);
  });

  group('Shopping visible (back allumé, compte dans la liste PostHog)', () {
    setUp(() {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(true);
    });

    List<String> rowKeys(WidgetTester tester) => [
      for (final e
          in find
              .descendant(
                of: find.byKey(const Key('home-hub-services')),
                matching: find.byType(HubServiceTile),
              )
              .evaluate())
        (e.widget as HubServiceTile).service.analyticsName,
    ];

    testWidgets('« J envoie » : 3ᵉ tuile, sans « Bientôt », ouvre /shopping', (
      tester,
    ) async {
      await pump(tester);

      expect(rowKeys(tester).take(3), [
        'send_parcel',
        'publish_trip',
        'shopping',
      ]);
      expect(find.text('Bientôt'), findsNothing);

      final tile = find.byKey(const Key('hub-service-shopping'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();

      expect(pushed, ['/shopping']);
      expect(find.text('Bientôt disponible sur Yadony'), findsNothing);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.homeHubServiceTapped,
          properties: {
            'service': 'shopping',
            'source': 'row',
            'soon': false,
            'mode': 'trips',
            'experience': 'test',
          },
        ),
      ).called(1);
    });

    testWidgets('« Je voyage » : tuile en dernier, ouvre /shopping', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.text('Je voyage'));
      await tester.pump();

      expect(rowKeys(tester).last, 'shopping');
      expect(find.text('Bientôt'), findsNothing);

      // Le squelette des colis à transporter s'anime sans fin :
      // pompes bornées plutôt que pumpAndSettle.
      Future<void> frames() async {
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      final tile = find.byKey(const Key('hub-service-shopping'));
      await tester.ensureVisible(tile);
      await frames();
      await tester.tap(tile);
      await frames();

      expect(pushed, ['/shopping']);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.homeHubServiceTapped,
          properties: {
            'service': 'shopping',
            'source': 'row',
            'soon': false,
            'mode': 'parcels',
            'experience': 'test',
          },
        ),
      ).called(1);
    });

    testWidgets('« Tous les services » : shopping sous « Envoyer », plus de '
        'famille « Bientôt »', (tester) async {
      await pump(tester);

      await tester.tap(find.text('Tout voir').first);
      await tester.pumpAndSettle();

      expect(find.text('Tous les services'), findsOneWidget);
      expect(find.text('Bientôt'), findsNothing);
      expect(find.byKey(const Key('hub-service-shopping')), findsNWidgets(2));

      // Dans la feuille, Shopping est rangé sous « Envoyer », avant
      // « Voyager ».
      final sheetTile = find.byKey(const Key('hub-service-shopping')).last;
      final send = tester.getTopLeft(find.text('Envoyer').last).dy;
      final travel = tester.getTopLeft(find.text('Voyager').last).dy;
      final tileY = tester.getTopLeft(sheetTile).dy;
      expect(send, lessThan(tileY));
      expect(tileY, lessThan(travel));

      // La toucher ferme la feuille et ouvre la vitrine.
      await tester.ensureVisible(sheetTile);
      await tester.pumpAndSettle();
      await tester.tap(sheetTile);
      await tester.pumpAndSettle();
      expect(find.text('Tous les services'), findsNothing);
      expect(pushed, ['/shopping']);
    });
  });

  testWidgets('drapeau allumé pendant que l accueil est ouvert : la tuile se '
      'reconstruit, puis redevient « Bientôt » s il s éteint', (tester) async {
    setShoppingAccountFlag(true);
    await pump(tester);
    expect(find.text('Bientôt'), findsOneWidget);

    setShoppingConfig(const ShoppingConfig(enabled: true));
    await tester.pump();
    expect(find.text('Bientôt'), findsNothing);

    resetShoppingFlagForTest();
    await tester.pump();
    expect(find.text('Bientôt'), findsOneWidget);
  });

  group('back allumé, compte hors de la liste du drapeau PostHog', () {
    setUp(() {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(false);
    });

    testWidgets('la tuile reste « Bientôt », en dernier, et n ouvre rien', (
      tester,
    ) async {
      await pump(tester);

      final keys = [
        for (final e
            in find
                .descendant(
                  of: find.byKey(const Key('home-hub-services')),
                  matching: find.byType(HubServiceTile),
                )
                .evaluate())
          (e.widget as HubServiceTile).service.analyticsName,
      ];
      expect(keys.last, 'shopping');
      expect(find.text('Bientôt'), findsOneWidget);

      final tile = find.byKey(const Key('hub-service-shopping'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pump();

      expect(find.text('Bientôt disponible sur Yadony'), findsOneWidget);
      expect(pushed, isEmpty);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.homeHubServiceTapped,
          properties: {
            'service': 'shopping',
            'source': 'row',
            'soon': true,
            'mode': 'trips',
            'experience': 'test',
          },
        ),
      ).called(1);
    });

    testWidgets('« Tous les services » : Shopping reste dans « Bientôt »', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.text('Tout voir').first);
      await tester.pumpAndSettle();

      expect(find.text('Tous les services'), findsOneWidget);
      expect(find.byKey(const Key('hub-service-shopping')), findsNWidgets(2));
      // Dans la feuille, Shopping n'est pas sous « Envoyer » : il reste dans
      // la famille « Bientôt », après « Voyager ».
      final sheetTile = find.byKey(const Key('hub-service-shopping')).last;
      final travel = tester.getTopLeft(find.text('Voyager').last).dy;
      expect(tester.getTopLeft(sheetTile).dy, greaterThan(travel));

      // La toucher n'ouvre rien.
      await tester.ensureVisible(sheetTile);
      await tester.pumpAndSettle();
      await tester.tap(sheetTile);
      await tester.pumpAndSettle();
      expect(pushed, isEmpty);
    });

    testWidgets('compte ajouté à la liste pendant que l accueil est ouvert '
        '(rechargement PostHog) : la tuile s ouvre, puis redevient '
        '« Bientôt » s il en est retiré', (tester) async {
      await pump(tester);
      expect(find.text('Bientôt'), findsOneWidget);

      setShoppingAccountFlag(true);
      await tester.pump();
      expect(find.text('Bientôt'), findsNothing);

      setShoppingAccountFlag(false);
      await tester.pump();
      expect(find.text('Bientôt'), findsOneWidget);
    });
  });

  testWidgets('un service ouvre son écran', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const Key('hub-service-send_parcel')));
    await tester.pumpAndSettle();

    expect(pushed, ['/parcels/send-intro']);
  });

  testWidgets('« Tout voir » ouvre « Tous les services », un service s ouvre '
      'après la fermeture', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Tout voir').first);
    await tester.pumpAndSettle();

    expect(find.text('Tous les services'), findsOneWidget);
    expect(find.text('Mon compte'), findsOneWidget);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.homeHubAllServicesOpened,
        properties: {'mode': 'trips', 'experience': 'test'},
      ),
    ).called(1);

    final referral = find.byKey(const Key('hub-service-referral')).last;
    await tester.ensureVisible(referral);
    await tester.pumpAndSettle();
    await tester.tap(referral);
    await tester.pumpAndSettle();

    expect(find.text('Tous les services'), findsNothing);
    expect(pushed, ['/profile/referral']);
  });

  testWidgets('l offre de parrainage ouvre le parrainage', (tester) async {
    await pump(tester);
    final offer = find.byKey(const Key('home-hub-offer-referral'));
    await tester.ensureVisible(offer);
    await tester.pumpAndSettle();

    await tester.tap(offer);
    await tester.pumpAndSettle();

    expect(pushed, ['/profile/referral']);
  });

  testWidgets('visiteur : aucune action lue ni affichée', (tester) async {
    getIt.unregister<FirebaseSessionProbe>();
    getIt.registerSingleton<FirebaseSessionProbe>(const _StubProbe(false));

    await pump(tester, travelerState: _PendingBids(3));

    expect(find.byKey(const Key('home-hub-actions')), findsNothing);
    verifyNever(() => travelerBids.add(any()));
  });

  testWidgets('HomeEntryScreen : groupe test → nouvel accueil', (tester) async {
    final experience = _MockExperience();
    whenListen(
      experience,
      const Stream<HomeExperience>.empty(),
      initialState: HomeExperience.test,
    );
    when(experience.resolve).thenAnswer((_) async {});
    getIt.registerSingleton<HomeExperienceCubit>(experience);

    await pump(tester, screen: const HomeEntryScreen());

    expect(find.byType(HomeHubScreen), findsOneWidget);
    verify(experience.resolve).called(1);
  });

  group('section route', () {
    late List<AnnouncementModel> departures;
    late List<AnnouncementModel> alternatives;
    late List<PackageRequestSearchItem> parcels;
    int? total;

    setUp(() {
      departures = [_trip('r1'), _trip('r2')];
      alternatives = const [];
      parcels = [_request('p1'), _request('p2')];
      total = null;
      when(
        () => flags.enabled(any(), onLate: any(named: 'onLate')),
      ).thenAnswer((_) async => true);
      when(
        () => routes.primary(any(), signedIn: any(named: 'signedIn')),
      ).thenAnswer((_) async => (route: _parisDakar, failed: false));
      when(
        () => routes.known(any(), signedIn: any(named: 'signedIn')),
      ).thenAnswer((_) async => [_parisDakar, _lyonBamako]);
      when(() => routes.remember(any(), any())).thenAnswer((_) async {});
      when(
        () => routes.hasActiveAlert(any(), any()),
      ).thenAnswer((_) async => false);
      when(
        () => tripRepo.searchAnnouncementsPage(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          departureDateFrom: any(named: 'departureDateFrom'),
          sortBy: any(named: 'sortBy'),
          recordSearch: false,
        ),
      ).thenAnswer((inv) async {
        final found = inv.namedArguments[#departureCity] == null
            ? alternatives
            : departures;
        return AnnouncementSearchPage(
          content: found,
          totalElements: total ?? found.length,
          page: 0,
        );
      });
      when(
        () => requestRepo.search(
          departure: any(named: 'departure'),
          arrival: any(named: 'arrival'),
        ),
      ).thenAnswer(
        (_) async => PackageRequestSearchPage(
          content: parcels,
          totalElements: total ?? parcels.length,
          page: 0,
          size: 20,
        ),
      );
    });

    void verifyEvent(String event, Map<String, Object> properties) => verify(
      () => analytics.logEvent(
        event,
        properties: {...properties, 'experience': 'test'},
      ),
    ).called(1);

    /// Nombre de chargements de la section depuis la dernière vérification.
    void expectLoads(int count, {bool signedIn = true}) => count == 0
        ? verifyNever(
            () => routes.primary(any(), signedIn: any(named: 'signedIn')),
          )
        : verify(() => routes.primary(any(), signedIn: signedIn)).called(count);

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(Key(key)));
      await settle(tester);
    }

    double topOf(WidgetTester tester, Finder finder) =>
        tester.getTopLeft(finder).dy;

    testWidgets('interrupteur éteint : aucune section, accueil inchangé', (
      tester,
    ) async {
      when(
        () => flags.enabled(any(), onLate: any(named: 'onLate')),
      ).thenAnswer((_) async => false);

      await pump(tester);

      expect(find.byType(HomeRouteSection), findsNothing);
      expect(find.text('Voyageurs disponibles'), findsOneWidget);
      expect(find.text('Autres voyageurs'), findsNothing);
      expect(find.byType(TravelerCard), findsNWidgets(2));
    });

    testWidgets('services, puis la route, puis « Autres voyageurs » sans les '
        'cartes de la route', (tester) async {
      await pump(
        tester,
        trips: AnnouncementSearchLoaded([
          _trip('a1', from: ' paris ', to: 'DAKAR'),
          _trip('a2', from: 'Lyon'),
          _trip('a3', from: 'Dakar', to: 'Paris'),
        ], totalElements: 25),
      );

      final services = find.byKey(const Key('home-hub-services'));
      final section = find.byType(HomeRouteSection);
      final others = find.text('Autres voyageurs');
      expect(topOf(tester, services), lessThan(topOf(tester, section)));
      expect(topOf(tester, section), lessThan(topOf(tester, others)));
      expect(find.text('Voyageurs disponibles'), findsNothing);
      expect(
        tester
            .widgetList<TravelerCard>(find.byType(TravelerCard))
            .map((c) => c.announcement.id),
        ['a2', 'a3'],
      );
      expect(find.text('Voir les 25 voyageurs'), findsOneWidget);
      verifyEvent(AnalyticsEvents.homeRouteShown, {
        'mode': 'trips',
        'source': 'request',
        'count': 2,
      });
    });

    testWidgets('les 5 cartes du carrousel sont prises après le retrait', (
      tester,
    ) async {
      await pump(
        tester,
        trips: AnnouncementSearchLoaded([
          for (var i = 0; i < 4; i++) _trip('route$i'),
          for (var i = 0; i < 6; i++) _trip('autre$i', from: 'Lyon'),
        ]),
      );

      expect(
        tester
            .widgetList<TravelerCard>(find.byType(TravelerCard))
            .map((c) => c.announcement.id),
        ['autre0', 'autre1', 'autre2', 'autre3', 'autre4'],
      );
    });

    testWidgets('carrousel vidé : il disparaît, son bouton reste et ouvre la '
        'liste sans filtre', (tester) async {
      await pump(
        tester,
        trips: AnnouncementSearchLoaded([_trip('a1')], totalElements: 25),
      );

      expect(find.byKey(const Key('home-hub-carousel')), findsNothing);
      expect(find.text('Autres voyageurs'), findsNothing);
      expect(find.text('Aucun voyageur pour le moment'), findsNothing);
      expect(find.text('Voir les 25 voyageurs'), findsOneWidget);

      await tapKey(tester, 'home-hub-see-all');

      expect(pushed, ['/home/recherche']);
      expect(pushedExtras, [null]);
      verifyEvent(AnalyticsEvents.homeHubResultsSeeAll, {
        'mode': 'trips',
        'count': 25,
        'source': 'button',
      });
    });

    testWidgets('tout est déjà dans la section : le bloc disparaît, bouton '
        'compris', (tester) async {
      await pump(
        tester,
        trips: AnnouncementSearchLoaded([
          _trip('r1'),
          _trip('r2'),
        ], totalElements: 2),
      );

      expect(find.byType(HomeRouteSection), findsOneWidget);
      expect(find.byKey(const Key('home-hub-see-all')), findsNothing);
      expect(find.byKey(const Key('home-hub-carousel')), findsNothing);
      expect(find.text('Autres voyageurs'), findsNothing);
    });

    testWidgets('un résultat retiré absent de la section (trajet complet) : le '
        'bouton reste', (tester) async {
      await pump(
        tester,
        trips: AnnouncementSearchLoaded([_trip('complet')], totalElements: 1),
      );

      expect(find.byKey(const Key('home-hub-carousel')), findsNothing);
      expect(find.byKey(const Key('home-hub-see-all')), findsOneWidget);
    });

    testWidgets(
      'son propre trajet reste dans le carrousel, même sur la route',
      (tester) async {
        await pump(
          tester,
          trips: AnnouncementSearchLoaded([
            _trip('mien', travelerId: 'me'),
            _trip('r1'),
          ]),
        );

        expect(
          tester
              .widgetList<TravelerCard>(find.byType(TravelerCard))
              .map((c) => c.announcement.id),
          ['mien'],
        );
        expect(find.text('Votre trajet'), findsOneWidget);
      },
    );

    testWidgets('départs de « Aussi vers… » retirés du carrousel', (
      tester,
    ) async {
      departures = const [];
      alternatives = [_trip('x1', from: 'Lyon')];
      await pump(
        tester,
        trips: AnnouncementSearchLoaded([
          _trip('x1', from: 'Lyon'),
          _trip('x2', from: 'Lyon'),
        ]),
      );

      expect(
        tester
            .widgetList<TravelerCard>(find.byType(TravelerCard))
            .map((c) => c.announcement.id),
        ['x2'],
      );
    });

    testWidgets('mode colis : le carrousel garde les colis de la route', (
      tester,
    ) async {
      givenParcels(3);
      await pump(tester);
      await tester.tap(find.text('Je voyage'));
      await settle(tester);

      expect(find.byType(HomeRouteParcelRow), findsNWidgets(2));
      expect(find.text('Colis à transporter'), findsOneWidget);
      expect(find.byType(PackageRequestListCard), findsNWidgets(3));
      verifyEvent(AnalyticsEvents.homeRouteShown, {
        'mode': 'parcels',
        'source': 'request',
        'count': 2,
      });
    });

    testWidgets('départ touché : sa fiche, sans la feuille des dates', (
      tester,
    ) async {
      departures = [
        _trip('r1'),
        _trip(
          'r2',
          otherDates: [
            SeriesDateModel(
              announcementId: 'r3',
              departureDate: DateTime(2026, 12, 22),
            ),
          ],
        ),
      ];
      await pump(tester);

      await tester.tap(find.byType(HomeRouteTripRow).at(1));
      await settle(tester);

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byKey(const Key('series-departures-list')), findsNothing);
      verifyEvent(AnalyticsEvents.homeRouteRowOpened, {
        'mode': 'trips',
        'position': 1,
        'kind': 'route',
      });
    });

    testWidgets('route vide : un départ proche touché est une alternative', (
      tester,
    ) async {
      departures = const [];
      alternatives = [_trip('x1', from: 'Lyon'), _trip('x2', from: 'Nice')];
      await pump(tester);

      await tester.tap(find.byType(HomeRouteTripRow).first);
      await settle(tester);

      expect(find.byType(BottomSheet), findsOneWidget);
      verifyEvent(AnalyticsEvents.homeRouteRowOpened, {
        'mode': 'trips',
        'position': 0,
        'kind': 'alternative',
      });
    });

    testWidgets('colis touché : son aperçu', (tester) async {
      await pump(tester);
      await tester.tap(find.text('Je voyage'));
      await settle(tester);

      await tester.tap(find.byType(HomeRouteParcelRow).at(1));
      await settle(tester);

      expect(pushed, ['/package-requests/p2/public']);
      verifyEvent(AnalyticsEvents.homeRouteRowOpened, {
        'mode': 'parcels',
        'position': 1,
        'kind': 'route',
      });
    });

    void expectRouteFilters(Object? extra) {
      final filters = extra! as HomeSearchFilters;
      expect(filters.departureCity, 'Paris');
      expect(filters.arrivalCity, 'Dakar');
      expect(filters.activeCount, 1);
    }

    testWidgets('« Voir les N départs » déplie, puis « Voir tout » ouvre la '
        'liste sur les deux villes', (tester) async {
      departures = [for (var i = 0; i < 4; i++) _trip('r$i')];
      total = 30;
      await pump(tester);
      expect(find.byType(HomeRouteTripRow), findsNWidgets(3));

      await tapKey(tester, 'home-route-more');
      expect(find.byType(HomeRouteTripRow), findsNWidgets(4));
      verifyEvent(AnalyticsEvents.homeRouteExpanded, {'count': 30});
      expect(pushed, isEmpty);

      await tapKey(tester, 'home-route-more');
      expect(pushed, ['/home/recherche']);
      expectRouteFilters(pushedExtras.single);
    });

    testWidgets('« Voir les N colis » ouvre la liste des colis sur les deux '
        'villes', (tester) async {
      total = 8;
      await pump(tester);
      await tester.tap(find.text('Je voyage'));
      await settle(tester);

      await tapKey(tester, 'home-route-more');

      expect(pushed, ['/home/recherche?mode=parcels']);
      expectRouteFilters(pushedExtras.single);
    });

    testWidgets('« Changer » : la route choisie s affiche', (tester) async {
      await pump(tester);

      await tapKey(tester, 'home-route-change');
      await tapKey(tester, 'home-route-pick-Lyon-Bamako');

      verify(() => routes.remember(SearchMode.trips, _lyonBamako)).called(1);
      verifyEvent(AnalyticsEvents.homeRouteChanged, {
        'mode': 'trips',
        'source': 'alert',
      });
      expect(
        tester
            .widget<HomeRouteSection>(find.byType(HomeRouteSection))
            .state
            .route,
        const HomeRoute(
          departureCity: 'Lyon',
          arrivalCity: 'Bamako',
          source: HomeRouteSource.recent,
        ),
      );
      expect(pushed, isEmpty);
    });

    testWidgets('« Autre trajet » ouvre la recherche', (tester) async {
      await pump(tester);

      await tapKey(tester, 'home-route-change');
      await tapKey(tester, 'home-route-other');

      expect(pushed, ['/recherche/composer']);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.homeRouteChanged,
          properties: any(named: 'properties'),
        ),
      );
    });

    testWidgets(
      'alerte enregistrée : « Alerte active » si elle couvre la route',
      (tester) async {
        departures = const [];
        final alerts = _MockAlertRepo();
        when(() => alerts.create(any())).thenAnswer(
          (_) async => CorridorAlertModel(
            id: 'al1',
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            active: true,
            createdAt: DateTime(2026, 12, 29),
            direction: AlertDirection.senderWantsTrips,
          ),
        );
        final cities = _MockCitySearch();
        when(() => cities.state).thenReturn(const CitySearchInitial());
        getIt
          ..registerFactory<CitySearchBloc>(() => cities)
          ..registerFactory<IContentCategoryRepository>(_FakeCategories.new)
          ..registerFactoryParam<
            CorridorAlertFormCubit,
            ({
              CorridorAlertModel? editing,
              AlertDirection direction,
              CorridorAlertDraft? prefill,
            }),
            void
          >(
            (params, _) => CorridorAlertFormCubit(
              alerts,
              analytics,
              initialDirection: params.direction,
              prefill: params.prefill,
            ),
          );
        registerFakeRecentCityStore();
        await pump(tester);

        // Fermé sans enregistrer : rien.
        await tapKey(tester, 'home-route-create-alert');
        await tester.tap(find.byTooltip(AppL10n.current.commonClose));
        await settle(tester);
        expect(find.text('Alerte active'), findsNothing);
        verifyNever(
          () => analytics.logEvent(
            AnalyticsEvents.homeRouteAlertCreated,
            properties: any(named: 'properties'),
          ),
        );

        // Villes changées dans le formulaire : l'alerte ne couvre pas la route,
        // le bouton reste, l'enregistrement est mesuré.
        await tapKey(tester, 'home-route-create-alert');
        await tapKey(tester, 'corridor-alert-submit');
        await settle(tester);
        expect(
          find.byKey(const Key('home-route-create-alert')),
          findsOneWidget,
        );
        verifyEvent(AnalyticsEvents.homeRouteAlertCreated, {'mode': 'trips'});

        when(
          () => routes.hasActiveAlert(any(), any()),
        ).thenAnswer((_) async => true);
        await tapKey(tester, 'home-route-create-alert');
        await tapKey(tester, 'corridor-alert-submit');
        await settle(tester);

        expect(find.byKey(const Key('home-route-create-alert')), findsNothing);
        expect(
          tester
              .widget<HomeRouteSection>(find.byType(HomeRouteSection))
              .state
              .alertActive,
          isTrue,
        );
        verifyEvent(AnalyticsEvents.homeRouteAlertCreated, {'mode': 'trips'});
      },
    );

    testWidgets('« Publier ma demande » ouvre la publication', (tester) async {
      departures = const [];
      await pump(tester);

      await tapKey(tester, 'home-route-publish');

      expect(pushed, ['/parcels/send-intro']);
    });

    testWidgets('recherche validée puis liste fermée : un seul rechargement, '
        'au retour ; le carrousel n est pas relu', (tester) async {
      await pump(tester);
      expectLoads(1);

      await tapKey(tester, 'home-hub-search');
      await tapKey(tester, 'stub-search');
      expect(pushed, ['/recherche/composer', '/home/recherche']);
      expectLoads(0);

      router.pop();
      await settle(tester);

      expectLoads(1);
      verify(() => announcements.add(any())).called(1);
      // Même route : pas de seconde mesure.
      verifyEvent(AnalyticsEvents.homeRouteShown, {
        'mode': 'trips',
        'source': 'request',
        'count': 2,
      });
    });

    testWidgets('recherche fermée sans rechercher : relue au retour après 60 s '
        'seulement', (tester) async {
      await pump(tester);
      expectLoads(1);

      await tapKey(tester, 'home-hub-search');
      await tapKey(tester, 'stub-close');
      expectLoads(0);

      await tapKey(tester, 'home-hub-search');
      now = now.add(const Duration(seconds: 60));
      expectLoads(0);
      await tapKey(tester, 'stub-close');
      expectLoads(1);
    });

    testWidgets('échec au premier chargement, réussite au retour', (
      tester,
    ) async {
      var online = false;
      when(
        () => routes.primary(any(), signedIn: any(named: 'signedIn')),
      ).thenAnswer((_) async {
        if (!online) throw Exception('réseau');
        return (route: _parisDakar, failed: false);
      });
      await pump(tester);
      expect(find.byType(HomeRouteSection), findsNothing);
      expect(find.text('Voyageurs disponibles'), findsOneWidget);

      online = true;
      await tapKey(tester, 'home-hub-search');
      await tapKey(tester, 'stub-close');

      expect(find.byType(HomeRouteSection), findsOneWidget);
      expect(find.byType(HomeRouteTripRow), findsNWidgets(2));
    });

    testWidgets('mode colis, recherche validée sur deux villes : elle devient '
        'la route affichée, lue une seule fois', (tester) async {
      searched = const HomeSearchFilters(
        departureCity: 'Lyon',
        arrivalCity: 'Bamako',
      );
      await pump(tester);
      await tester.tap(find.text('Je voyage'));
      await settle(tester);
      clearInteractions(requestRepo);
      expectLoads(2);

      await tapKey(tester, 'home-route-change');
      await tapKey(tester, 'home-route-other');
      await tapKey(tester, 'stub-search');
      expect(pushed.last, '/home/recherche?mode=parcels');
      router.pop();
      await settle(tester);

      final shown = tester
          .widget<HomeRouteSection>(find.byType(HomeRouteSection))
          .state
          .route;
      expect(shown?.departureCity, 'Lyon');
      expect(shown?.arrivalCity, 'Bamako');
      expect(shown?.source, HomeRouteSource.recent);
      verify(
        () => requestRepo.search(departure: 'Lyon', arrival: 'Bamako'),
      ).called(1);
      expectLoads(0);
    });

    group('parcours réel', () {
      late SearchRecentsStore recents;
      late _MockCityRepo cities;

      setUp(() async {
        final box = await Hive.openBox<dynamic>(
          'home_hub_route_test',
          bytes: Uint8List(0),
        );
        addTearDown(box.close);
        recents = SearchRecentsStore(box);
        cities = _MockCityRepo();
        when(() => cities.searchCities(any())).thenAnswer((_) async => []);
        when(() => cities.getPopularCorridors()).thenAnswer((_) async => []);
        when(
          () => tripRepo.countAnnouncements(
            departureCity: any(named: 'departureCity'),
            arrivalCity: any(named: 'arrivalCity'),
            departureDateFrom: any(named: 'departureDateFrom'),
            departureDateTo: any(named: 'departureDateTo'),
            minAvailableKg: any(named: 'minAvailableKg'),
            maxAvailableKg: any(named: 'maxAvailableKg'),
            maxPricePerKg: any(named: 'maxPricePerKg'),
            gpProOnly: any(named: 'gpProOnly'),
            minRating: any(named: 'minRating'),
            weekendOnly: any(named: 'weekendOnly'),
            transportMode: any(named: 'transportMode'),
            kycVerifiedOnly: any(named: 'kycVerifiedOnly'),
            contentType: any(named: 'contentType'),
            userLat: any(named: 'userLat'),
            userLng: any(named: 'userLng'),
            radiusKm: any(named: 'radiusKm'),
            urgent: any(named: 'urgent'),
            maxStops: any(named: 'maxStops'),
            paymentMethods: any(named: 'paymentMethods'),
          ),
        ).thenAnswer((_) async => 1);
        final alerts = _MockAlertRepo();
        when(
          () => alerts.getMyAlerts(direction: any(named: 'direction')),
        ).thenAnswer((_) async => []);
        when(() => requestRepo.findMine()).thenAnswer(
          (_) async => const PackageRequestPage(
            content: [],
            totalElements: 0,
            page: 0,
            size: 20,
          ),
        );
        getIt
          ..registerFactory<CitySearchBloc>(() => CitySearchBloc(cities))
          ..registerFactory<IContentCategoryRepository>(_FakeCategories.new)
          ..unregister<HomeRouteCubit>()
          ..registerFactory<HomeRouteCubit>(
            () => HomeRouteCubit(
              routes: HomeRouteRepository(
                recents: recents,
                requests: requestRepo,
                alerts: alerts,
                announcements: tripRepo,
                now: () => now,
              ),
              announcements: tripRepo,
              requests: requestRepo,
              flags: flags,
              now: () => now,
            ),
          );
        registerFakeRecentCityStore();
      });

      testWidgets('Paris → Abidjan cherché dans le vrai écran : la section '
          's affiche au retour', (tester) async {
        departures = [_trip('r1', to: 'Abidjan')];
        composer = (mode) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (_) => SearchComposerBloc(
                tripRepo,
                requestRepo,
                analytics,
                mode: mode,
                initialFilters: const HomeSearchFilters(),
              ),
            ),
            BlocProvider(
              create: (_) => ComposerQuickSearchCubit(
                mode: mode,
                cities: cities,
                people: _MockPeople(),
                recents: recents,
                analytics: analytics,
              ),
            ),
          ],
          child: SearchComposerScreen(
            mode: mode,
            initialFilters: const HomeSearchFilters(),
            hubStyle: true,
          ),
        );
        await pump(tester);
        expect(find.byType(HomeRouteSection), findsNothing);

        await tapKey(tester, 'home-hub-search');
        for (final (key, city) in [
          ('composer-departure-city', 'Paris'),
          ('composer-arrival-city', 'Abidjan'),
        ]) {
          await tester.enterText(find.byKey(Key(key)), city);
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await settle(tester);
        }
        await tester.tap(find.text('Rechercher (1)'));
        await settle(tester);
        expect(pushed.last, '/home/recherche');
        router.pop();
        await settle(tester);

        final section = tester.widget<HomeRouteSection>(
          find.byType(HomeRouteSection),
        );
        expect(
          section.state.route,
          const HomeRoute(
            departureCity: 'Paris',
            arrivalCity: 'Abidjan',
            source: HomeRouteSource.recent,
          ),
        );
        expect(find.text('1 départ · recherche récente'), findsOneWidget);
        expect(find.byType(HomeRouteTripRow), findsOneWidget);
      });
    });

    testWidgets('sous la barre d onglets : rechargée au retour de la liste et '
        'd un autre onglet', (tester) async {
      await pump(tester, tabs: true);
      expectLoads(1);

      await tapKey(tester, 'home-hub-see-all');
      expect(pushed, ['/home/recherche']);
      now = now.add(const Duration(minutes: 2));
      expectLoads(0);
      router.pop();
      await settle(tester);
      expectLoads(1);

      router.go('/activites');
      await settle(tester);
      now = now.add(const Duration(minutes: 2));
      expectLoads(0);
      router.go('/');
      await settle(tester);
      expectLoads(1);
    });

    testWidgets('changement de mode : la route des colis est chargée', (
      tester,
    ) async {
      await pump(tester);
      expectLoads(1);

      await tester.tap(find.text('Je voyage'));
      await settle(tester);

      verify(
        () => routes.primary(SearchMode.parcels, signedIn: true),
      ).called(1);
      expectLoads(0);
    });

    testWidgets('interrupteurs rechargés : une seule relecture pour une '
        'rafale, aucune sous un autre écran', (tester) async {
      await pump(tester);
      expectLoads(1);

      flagsReloaded
        ..add(null)
        ..add(null);
      await settle(tester);
      expectLoads(1);

      await tapKey(tester, 'home-hub-search');
      flagsReloaded.add(null);
      await settle(tester);
      expectLoads(0);

      // L'interrupteur a pu s'éteindre pendant ce temps : relu au retour, même
      // avant 60 s.
      when(
        () => flags.enabled(any(), onLate: any(named: 'onLate')),
      ).thenAnswer((_) async => false);
      await tapKey(tester, 'stub-close');
      expect(find.byType(HomeRouteSection), findsNothing);
    });

    testWidgets('compte connecté changé : relue pour lui ; un état de passage '
        'ne la cache pas', (tester) async {
      departures = [_trip('r1', travelerId: 'user2'), _trip('r2')];
      final authStates = StreamController<AuthState>();
      addTearDown(authStates.close);
      await pump(tester, authStates: authStates.stream);
      expectLoads(1);
      expect(find.byType(HomeRouteTripRow), findsNWidgets(2));

      authStates.add(const AuthLoading());
      await settle(tester);
      authStates.add(_signedIn);
      await settle(tester);
      expectLoads(0);
      expect(find.byType(HomeRouteTripRow), findsNWidgets(2));

      authStates.add(AuthAuthenticated(_signedIn.user.copyWith(id: 'user2')));
      await settle(tester);

      expectLoads(1);
      // Son propre départ n'est pas montré.
      expect(find.byType(HomeRouteTripRow), findsOneWidget);
    });

    testWidgets('session ouverte, compte pas encore lu : on l attend', (
      tester,
    ) async {
      final authStates = StreamController<AuthState>();
      addTearDown(authStates.close);
      await pump(
        tester,
        authState: const AuthLoading(),
        authStates: authStates.stream,
      );
      expectLoads(0);

      authStates.add(_signedIn);
      await settle(tester);

      expectLoads(1);
      expect(find.byType(HomeRouteSection), findsOneWidget);
    });

    testWidgets('visiteur : chargée sans compte', (tester) async {
      getIt.unregister<FirebaseSessionProbe>();
      getIt.registerSingleton<FirebaseSessionProbe>(const _StubProbe(false));

      await pump(tester, authState: const AuthGuestSessionReady());

      expectLoads(1, signedIn: false);
      expect(find.byType(HomeRouteSection), findsOneWidget);
    });
  });

  // En dernier dans le fichier : les vraies polices, sans lesquelles la carte
  // ne grandit pas en anglais, restent chargées pour la suite.
  group('vraies polices', () {
    setUpAll(loadAppFonts);

    testWidgets('langue changée accueil ouvert : aucune carte coupée', (
      tester,
    ) async {
      final locale = ValueNotifier(const Locale('fr'));
      addTearDown(locale.dispose);
      await pump(
        tester,
        locale: locale,
        width: 411,
        trips: AnnouncementSearchLoaded([
          // Données de la recette : valise de 23 kg et plusieurs départs. En
          // anglais, la ligne des repères prend plus de place.
          _trip(
            'a1',
            travelerId: 'me',
            uniqueViewerCount: 1,
            availableKg: 23,
            capacityUnit: 'SUITCASE_23KG',
            otherDates: [
              for (final day in [25, 26, 28])
                SeriesDateModel(
                  announcementId: 's$day',
                  departureDate: DateTime(2026, 12, day),
                ),
            ],
          ),
          _trip('a2'),
        ]),
      );
      for (final language in ['en', 'fr']) {
        locale.value = Locale(language);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: language);
        final cards = find.byType(TravelerCard);
        expect(tester.getSize(cards.at(0)), tester.getSize(cards.at(1)));
      }
    });
  });
}
