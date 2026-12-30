import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/firebase_session_probe.dart';
import 'package:dony/features/auth/bloc/active_role_cubit.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/favorites/bloc/favorite_ids_cubit.dart';
import 'package:dony/features/home/bloc/home_experience_cubit.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/home/presentation/home_entry_screen.dart';
import 'package:dony/features/home/presentation/home_hub_screen.dart';
import 'package:dony/features/home/presentation/widgets/home_hub_services.dart';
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
import 'package:dony/features/matching/data/models/series_date_model.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/features/notifications/bloc/notification_bloc.dart';
import 'package:dony/features/notifications/bloc/notification_event.dart';
import 'package:dony/features/notifications/bloc/notification_state.dart';
import 'package:dony/features/package_request/bloc/negotiation_list_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_search_bloc.dart';
import 'package:dony/features/package_request/data/models/package_request_search_item.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/presentation/widgets/package_request_list_card.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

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
  int? uniqueViewerCount,
  double availableKg = 10,
  String? capacityUnit,
  List<SeriesDateModel> otherDates = const [],
}) => AnnouncementModel(
  id: id,
  travelerId: travelerId,
  uniqueViewerCount: uniqueViewerCount,
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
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

  setUpAll(() {
    registerFallbackValue(_FakeAnnouncementEvent());
    registerFallbackValue(const SearchFiltersChanged());
    registerFallbackValue(const TravelerBidsRequested());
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

    announcements = _MockAnnouncementBloc();
    pushed = [];
    pushedExtras = [];
  });

  tearDown(() async {
    resetShoppingFlagForTest();
    await getIt.reset();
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

    Widget stub(String name) => Text('route:$name');
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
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
        ),
        GoRoute(
          path: '/recherche/composer',
          builder: (context, state) {
            pushed.add(state.uri.toString());
            return Scaffold(
              body: Column(
                children: [
                  TextButton(
                    key: const Key('stub-search'),
                    onPressed: () => context.pop(
                      const HomeSearchFilters().copyWith(urgentOnly: true),
                    ),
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
          '/home/recherche',
          '/demandes',
          '/negotiations',
          '/profile/referral',
          '/parcels/send-intro',
          '/shopping',
          '/announcements/:id/trip',
        ])
          GoRoute(
            path: path,
            builder: (_, state) {
              pushed.add(state.uri.toString());
              pushedExtras.add(state.extra);
              return stub(state.uri.toString());
            },
          ),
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
