// Vitrine du profil d'un GP Pro (lot A) : en-tête, onglets, barre du bas,
// envoi d'un colis avec articles pré-remplis.

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/matching/data/repositories/bid_negotiation_repository.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/matching/presentation/widgets/create_bid_bottom_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/traveler_card.dart';
import 'package:dony/features/messaging/bloc/ask_question/ask_question_cubit.dart';
import 'package:dony/features/price_grid/data/models/public_price_grid.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:dony/features/profile/bloc/gp_pro_showcase_cubit.dart';
import 'package:dony/features/profile/bloc/open_listings_cubit.dart';
import 'package:dony/features/profile/bloc/profile_public_bloc.dart';
import 'package:dony/features/profile/bloc/profile_public_event.dart';
import 'package:dony/features/profile/bloc/profile_public_state.dart';
import 'package:dony/features/profile/data/models/open_listing.dart';
import 'package:dony/features/profile/data/models/profile_public_model.dart';
import 'package:dony/features/profile/presentation/screens/profile_public_screen.dart';
import 'package:dony/features/ratings/data/models/rating_summary.dart';
import 'package:dony/features/subscriptions/bloc/traveler_subscribe_bloc.dart';
import 'package:dony/features/subscriptions/bloc/traveler_subscribe_event.dart';
import 'package:dony/features/subscriptions/bloc/traveler_subscribe_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/l10n_test_helpers.dart';
import '../../data/models/open_listing_test.dart' show tripJson;

class _MockProfileBloc extends MockBloc<ProfilePublicEvent, ProfilePublicState>
    implements ProfilePublicBloc {}

class _MockSubscribeBloc
    extends MockBloc<TravelerSubscribeEvent, TravelerSubscribeState>
    implements TravelerSubscribeBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockListings extends MockCubit<OpenListingsState>
    implements OpenListingsCubit {}

class _MockRepo extends Mock implements PriceGridRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _FakeSubscribeEvent extends Fake implements TravelerSubscribeEvent {}

class _MockBids extends Mock implements BidRepository {}

class _MockNegotiations extends Mock implements BidNegotiationRepository {}

class _MockAsk extends MockCubit<AskQuestionState>
    implements AskQuestionCubit {}

const _proId = 'pro-1';

const _pro = ProfilePublicModel(
  userId: _proId,
  displayName: 'Baobab Express',
  kycVerified: true,
  isProAccount: false,
  gpPro: true,
  completedBidsCount: 80,
  completedTripsCount: 64,
  averageRating: 4.8,
  ratingCount: 7,
  memberSince: 'mars 2025',
  badges: [],
);

final _ratings = RatingSummary(
  averageRating: 4.8,
  ratingCount: 7,
  distribution: const {1: 0, 2: 0, 3: 0, 4: 2, 5: 5},
  ratings: [
    RatingItem(
      stars: 5,
      comment: 'Colis arrivé en deux jours',
      createdAt: DateTime.utc(2026, 12, 2),
      excluded: false,
      authorName: 'Fatou N.',
    ),
  ],
  page: 0,
  totalPages: 1,
);

const _grid = PublicPriceGrid(
  currency: 'EUR',
  priceBeforeServiceFee: false,
  items: [
    PublicPriceGridItem(label: 'Téléphone', unitPriceDisplay: 42),
    PublicPriceGridItem(label: 'Document', unitPriceDisplay: 10.5),
  ],
);

Map<String, dynamic> _trip(String id, {bool withPhone = true}) => {
  ...tripJson(),
  'id': id,
  'travelerId': _proId,
  'arrivalCity': id == 't1' ? 'Dakar' : 'Abidjan',
  if (withPhone) 'pricingMode': 'MIXED',
  if (withPhone)
    'priceGridItems': [
      {'id': 'g-$id', 'label': 'Téléphone', 'unitPriceDisplay': 42},
    ],
};

_MockListings _listings(
  List<Map<String, dynamic>> trips, {
  OpenListingsState? override,
}) {
  final cubit = _MockListings();
  final state =
      override ??
      OpenListingsLoaded(
        items: [
          for (final t in trips)
            OpenListing.fromJson({
              'kind': 'TRIP',
              'publishedAt': DateTime.now().toUtc().toIso8601String(),
              'trip': t,
            })!,
        ],
      );
  when(() => cubit.state).thenReturn(state);
  when(() => cubit.stream).thenAnswer((_) => Stream.value(state));
  return cubit;
}

class _Harness {
  _Harness({
    this.profile = _pro,
    PublicPriceGrid? grid = _grid,
    List<Map<String, dynamic>>? trips,
    this.viewerId = 'viewer-1',
    OpenListingsState? listingsState,
  }) {
    when(() => repo.getPublicGrid(any())).thenAnswer((_) async => grid);
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    listings = _listings(trips ?? [_trip('t1')], override: listingsState);
    when(() => listings.load(any())).thenAnswer((_) async {});
    const ready = TravelerSubscribeState(status: TravelerSubscribeStatus.ready);
    when(() => subscribe.state).thenReturn(ready);
    when(() => subscribe.stream).thenAnswer((_) => Stream.value(ready));
    final loaded = ProfilePublicLoaded(
      profile: profile,
      recentRatings: _ratings,
    );
    when(() => profileBloc.state).thenReturn(loaded);
    when(() => profileBloc.stream).thenAnswer((_) => Stream.value(loaded));
    final auth = AuthAuthenticated(
      UserModel(
        id: viewerId,
        phoneNumber: '+33600000001',
        roles: const ['ROLE_SENDER'],
        kycStatus: 'VERIFIED',
        status: 'ACTIVE',
      ),
    );
    when(() => authBloc.state).thenReturn(auth);
    when(() => authBloc.stream).thenAnswer((_) => Stream.value(auth));
  }

  final ProfilePublicModel profile;
  final String viewerId;
  final repo = _MockRepo();
  final analytics = _MockAnalytics();
  final profileBloc = _MockProfileBloc();
  final subscribe = _MockSubscribeBloc();
  final authBloc = _MockAuthBloc();
  late final _MockListings listings;
  CreateBidArgs? openedBid;

  Widget build() => MultiBlocProvider(
    providers: [
      BlocProvider<ProfilePublicBloc>.value(value: profileBloc),
      BlocProvider<TravelerSubscribeBloc>.value(value: subscribe),
      BlocProvider<AuthBloc>.value(value: authBloc),
      BlocProvider<OpenListingsCubit>.value(value: listings),
      BlocProvider<GpProShowcaseCubit>(
        create: (_) => GpProShowcaseCubit(repo, analytics),
      ),
    ],
    child: MaterialApp.router(
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const ProfilePublicScreen(userId: _proId),
          ),
          GoRoute(
            path: '/bids/new',
            builder: (context, state) {
              openedBid = state.extra! as CreateBidArgs;
              return Scaffold(
                body: TextButton(
                  onPressed: () => context.pop(),
                  child: const Text('Demande ouverte'),
                ),
              );
            },
          ),
          GoRoute(
            path: '/bids/:id',
            builder: (_, state) =>
                Scaffold(body: Text('Colis ${state.pathParameters['id']}')),
          ),
        ],
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, _Harness h) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(h.build());
  await tester.pumpAndSettle();
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(Key('gp-tab-$label')));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => registerFallbackValue(_FakeSubscribeEvent()));

  testWidgets('GP Pro : vitrine, carte d identité, chiffres et barre du bas', (
    tester,
  ) async {
    await _pump(tester, _Harness());

    expect(find.byKey(const Key('gp-showcase')), findsOneWidget);
    expect(find.byKey(const Key('gp-showcase-identity')), findsOneWidget);
    expect(find.text('Baobab Express'), findsWidgets);
    expect(find.text('64'), findsOneWidget);
    expect(find.text('trajets faits'), findsOneWidget);
    expect(find.text('7 avis'), findsOneWidget);
    expect(find.text('1 départ ouvert'), findsOneWidget);
    expect(find.text('Envoyer un colis'), findsOneWidget);
  });

  testWidgets('couleurs neutres : carte blanche, bandeau gris, étiquettes '
      'blanches, « S abonner » sans aplat bleu', (tester) async {
    await _pump(tester, _Harness());
    final cs = Theme.of(
      tester.element(find.byKey(const Key('gp-showcase'))),
    ).colorScheme;

    final card = tester.widget<DecoratedBox>(
      find.byKey(const Key('gp-showcase-identity')),
    );
    expect((card.decoration as BoxDecoration).color, cs.surface);
    final band = tester.widget<Container>(
      find.byKey(const Key('gp-showcase-band')),
    );
    expect(band.color, cs.surfaceContainerHighest);
    expect(find.byType(FilledButton), findsNothing);

    await _openTab(tester, 'Prix');
    final tag = tester.widget<Container>(
      find.byKey(const Key('gp-price-Téléphone')),
    );
    expect((tag.decoration! as BoxDecoration).color, cs.surface);
  });

  testWidgets('étiquette de prix : le bouton − a une bordure visible', (
    tester,
  ) async {
    await _pump(tester, _Harness());
    await _openTab(tester, 'Prix');
    final minus = find.descendant(
      of: find.bySemanticsLabel('Retirer : Téléphone'),
      matching: find.byType(Container),
    );
    final box =
        tester.widget<Container>(minus.first).decoration! as BoxDecoration;
    expect(box.border, isNotNull);
  });

  testWidgets('affiche validée : dans le bandeau, cadrée, ouverte au toucher ; '
      'phrase sous le nom', (tester) async {
    const withPoster = ProfilePublicModel(
      userId: _proId,
      displayName: 'Baobab Express',
      kycVerified: true,
      isProAccount: false,
      gpPro: true,
      completedBidsCount: 80,
      averageRating: 4.8,
      ratingCount: 7,
      memberSince: 'mars 2025',
      badges: [],
      posterUrl: 'https://cdn.example/poster.jpg',
      posterFocalY: 0.25,
      tagline: 'Un départ chaque jeudi',
    );
    await _pump(tester, _Harness(profile: withPoster));

    final poster = find.byKey(const Key('gp-showcase-poster'));
    expect(poster, findsOneWidget);
    expect(find.text('Un départ chaque jeudi'), findsOneWidget);
    final image = tester.widget<DonyImage>(
      find.descendant(of: poster, matching: find.byType(DonyImage)),
    );
    expect(image.url, 'https://cdn.example/poster.jpg');
    expect(image.alignment, const Alignment(0, -0.5));
  });

  testWidgets('sans affiche : bandeau gris, aucune phrase', (tester) async {
    await _pump(tester, _Harness());
    expect(find.byKey(const Key('gp-showcase-poster')), findsNothing);
    expect(find.byKey(const Key('gp-showcase-tagline')), findsNothing);
  });

  testWidgets('pas GP Pro : présentation classique, sans vitrine', (
    tester,
  ) async {
    const plain = ProfilePublicModel(
      userId: _proId,
      displayName: 'Fatou Diallo',
      kycVerified: true,
      isProAccount: false,
      gpPro: false,
      completedBidsCount: 3,
      averageRating: 4.5,
      ratingCount: 1,
      memberSince: 'mars 2025',
      badges: [],
    );
    final h = _Harness(profile: plain);
    await _pump(tester, h);

    expect(find.byKey(const Key('gp-showcase')), findsNothing);
    expect(find.text('Envoyer un colis'), findsNothing);
    verifyNever(() => h.repo.getPublicGrid(any()));
  });

  testWidgets('son propre profil : aperçu sans barre d action', (tester) async {
    await _pump(tester, _Harness(viewerId: _proId));

    expect(find.byKey(const Key('gp-showcase')), findsOneWidget);
    expect(find.byKey(const Key('gp-send-parcel')), findsNothing);
  });

  testWidgets('Prix : choisir des articles affiche le total et « Choisir un '
      'trajet » ; l article arrive pré-rempli dans la demande', (tester) async {
    final h = _Harness();
    await _pump(tester, h);
    await _openTab(tester, 'Prix');

    expect(find.text('Le prix de vos articles'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Ajouter : Téléphone'));
    await tester.tap(find.bySemanticsLabel('Ajouter : Document'));
    await tester.pumpAndSettle();

    expect(find.text('2 articles'), findsOneWidget);
    expect(find.byKey(const Key('gp-selection-total')), findsOneWidget);
    await tester.tap(find.byKey(const Key('gp-choose-trip')));
    await tester.pumpAndSettle();

    expect(find.text('Demande ouverte'), findsOneWidget);
    expect(h.openedBid!.announcement.id, 't1');
    expect(h.openedBid!.initialGridQuantities, {'g-t1': 1});
  });

  testWidgets('Prix sans grille (ancien back, aucun prix) : tout au kilo', (
    tester,
  ) async {
    await _pump(tester, _Harness(grid: null));
    await _openTab(tester, 'Prix');

    expect(find.text('Tout se paie au kilo'), findsOneWidget);
    expect(find.byKey(const Key('gp-prices-per-kg')), findsOneWidget);
    // Un seul titre « au kilo » : la carte porte le prix, pas un second titre.
    expect(find.text('Tout le reste, au kilo'), findsNothing);
  });

  testWidgets('bandeau : villes du prochain départ séparées par un avion', (
    tester,
  ) async {
    await _pump(tester, _Harness());
    final band = find.byKey(const Key('gp-showcase-band'));
    expect(
      find.descendant(of: band, matching: find.text('Paris')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: band, matching: find.text('Dakar')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: band, matching: find.byType(DonyIcon)),
      findsOneWidget,
    );
  });

  testWidgets(
    'aucun avis : pas de note affichée, même si le serveur en envoie',
    (tester) async {
      const noReviews = ProfilePublicModel(
        userId: _proId,
        displayName: 'Baobab Express',
        kycVerified: true,
        isProAccount: false,
        gpPro: true,
        completedBidsCount: 0,
        averageRating: 4.8,
        ratingCount: 0,
        memberSince: 'mars 2025',
        badges: [],
      );
      await _pump(tester, _Harness(profile: noReviews));
      final stat = find.byKey(const Key('gp-stat-rating'));
      expect(
        find.descendant(of: stat, matching: find.text('4,8')),
        findsNothing,
      );
      expect(find.descendant(of: stat, matching: find.text('-')), findsNothing);
      expect(
        find.descendant(of: stat, matching: find.text('Nouveau')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: stat, matching: find.text('aucun avis')),
        findsNothing,
      );
    },
  );

  testWidgets('départs rangés par date : le bandeau montre le plus proche', (
    tester,
  ) async {
    final later = {
      ..._trip('t1'),
      'departureDate': DateTime(2027, 1, 13).toIso8601String(),
    };
    final sooner = {
      ..._trip('t2'),
      'departureDate': DateTime(2026, 12, 14).toIso8601String(),
    };
    await _pump(tester, _Harness(trips: [later, sooner]));
    final band = find.byKey(const Key('gp-showcase-band'));
    expect(
      find.descendant(of: band, matching: find.text('Abidjan')),
      findsOneWidget,
    );
  });

  testWidgets('Avis : note, nombre et derniers avis', (tester) async {
    await _pump(tester, _Harness());
    await _openTab(tester, 'Avis');

    expect(find.byKey(const Key('gp-reviews-average')), findsOneWidget);
    expect(find.text('sur 7 avis'), findsOneWidget);
    expect(find.text('Colis arrivé en deux jours'), findsOneWidget);
  });

  testWidgets('aucun départ ouvert : « Envoyer un colis » propose de '
      's abonner', (tester) async {
    final h = _Harness(trips: const []);
    await _pump(tester, h);

    expect(find.text('Aucun départ ouvert'), findsOneWidget);
    await tester.tap(find.byKey(const Key('gp-send-parcel')));
    await tester.pumpAndSettle();

    expect(find.textContaining("n'a pas de départ ouvert"), findsOneWidget);
    await tester.tap(find.byKey(const Key('gp-no-trip-follow')));
    await tester.pumpAndSettle();
    verify(() => h.subscribe.add(const SubscribePressed())).called(1);
  });

  testWidgets('plusieurs départs : on choisit, et l on voit si les articles '
      'passent', (tester) async {
    final h = _Harness(trips: [_trip('t1'), _trip('t2', withPhone: false)]);
    await _pump(tester, h);
    await _openTab(tester, 'Prix');
    await tester.tap(find.bySemanticsLabel('Ajouter : Téléphone'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gp-choose-trip')));
    await tester.pumpAndSettle();

    expect(find.text('Quel départ ?'), findsOneWidget);
    expect(find.text('Vos articles passent'), findsOneWidget);
    expect(find.text('Au kilo seulement'), findsOneWidget);

    await tester.tap(find.byKey(const Key('gp-trip-choice-t2')));
    await tester.pumpAndSettle();
    expect(h.openedBid!.announcement.id, 't2');
    expect(h.openedBid!.initialGridQuantities, isEmpty);
  });

  testWidgets('anglais, 360 dp : barre du bas et onglets sur une ligne', (
    tester,
  ) async {
    useEnglish();
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_Harness().build());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Send a parcel'), findsOneWidget);
    expect(find.text('Reviews'), findsOneWidget);
    final button = tester.getSize(find.byKey(const Key('gp-send-parcel')));
    expect(button.height, lessThanOrEqualTo(56));
  });

  group('relecture', () {
    tearDown(() async => getIt.reset());

    testWidgets('départs en échec : message et relance, jamais « aucun '
        'départ »', (tester) async {
      final h = _Harness(listingsState: const OpenListingsFailed());
      await _pump(tester, h);

      expect(find.byKey(const Key('gp-trips-error')), findsOneWidget);
      expect(find.text('Aucun départ ouvert'), findsNothing);
      await tester.tap(find.text('Réessayer'));
      verify(() => h.listings.load(_proId)).called(1);

      await tester.tap(find.byKey(const Key('gp-send-parcel')));
      await tester.pumpAndSettle();
      expect(find.textContaining("n'a pas de départ ouvert"), findsNothing);
      verify(() => h.listings.load(_proId)).called(1);
    });

    testWidgets('départs en cours de chargement : le bouton n affirme rien', (
      tester,
    ) async {
      final h = _Harness(listingsState: const OpenListingsLoading());
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(h.build());
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const Key('gp-send-parcel')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.textContaining("n'a pas de départ ouvert"), findsNothing);
      expect(h.openedBid, isNull);
    });

    testWidgets('aucun départ ouvert : « Écrire » pose la question au GP Pro, '
        'sans feuille', (tester) async {
      final ask = _MockAsk();
      whenListen(
        ask,
        const Stream<AskQuestionState>.empty(),
        initialState: const AskQuestionIdle(),
      );
      when(
        () => ask.askTraveler(
          any(),
          knownKycStatus: any(named: 'knownKycStatus'),
        ),
      ).thenAnswer((_) async {});
      getIt.registerFactory<AskQuestionCubit>(() => ask);

      await _pump(tester, _Harness(trips: const []));
      await tester.tap(find.byKey(const Key('gp-message')));
      await tester.pumpAndSettle();

      verify(
        () => ask.askTraveler(_proId, knownKycStatus: 'VERIFIED'),
      ).called(1);
      verifyNever(
        () => ask.ask(any(), knownKycStatus: any(named: 'knownKycStatus')),
      );
      expect(find.textContaining("n'a pas de départ ouvert"), findsNothing);
    });

    testWidgets('aucun départ ouvert, ancien back : repli sur la feuille « pas '
        'de départ »', (tester) async {
      final ask = _MockAsk();
      whenListen(
        ask,
        Stream<AskQuestionState>.fromIterable(const [
          AskQuestionNoTripFallback(),
          AskQuestionIdle(),
        ]),
        initialState: const AskQuestionIdle(),
      );
      when(
        () => ask.askTraveler(
          any(),
          knownKycStatus: any(named: 'knownKycStatus'),
        ),
      ).thenAnswer((_) async {});
      getIt.registerFactory<AskQuestionCubit>(() => ask);

      await _pump(tester, _Harness(trips: const []));
      await tester.pumpAndSettle();

      expect(find.textContaining("n'a pas de départ ouvert"), findsOneWidget);
    });

    testWidgets('aucun départ ouvert, questions déjà constatées absentes : '
        'feuille « pas de départ », aucun appel', (tester) async {
      final ask = _MockAsk();
      whenListen(
        ask,
        const Stream<AskQuestionState>.empty(),
        initialState: const AskQuestionHidden(),
      );
      getIt.registerFactory<AskQuestionCubit>(() => ask);

      await _pump(tester, _Harness(trips: const []));
      await tester.tap(find.byKey(const Key('gp-message')));
      await tester.pumpAndSettle();

      expect(find.textContaining("n'a pas de départ ouvert"), findsOneWidget);
      verifyNever(
        () => ask.askTraveler(
          any(),
          knownKycStatus: any(named: 'knownKycStatus'),
        ),
      );
    });

    testWidgets('demande déjà en cours sur ce départ : « Envoyer un colis » et '
        '« Écrire » ouvrent le colis, pas un nouveau formulaire ni une '
        'question', (tester) async {
      final bids = _MockBids();
      final negotiations = _MockNegotiations();
      when(
        () => bids.getMyBidsFiltered(
          statuses: any(named: 'statuses'),
          announcementId: any(named: 'announcementId'),
          maxPages: any(named: 'maxPages'),
        ),
      ).thenAnswer(
        (_) async => [
          BidModel(
            id: 'b9',
            announcementId: 't1',
            senderId: 'viewer-1',
            status: 'ACCEPTED',
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        ],
      );
      when(negotiations.myNegotiations).thenAnswer((_) async => const []);
      final ask = _MockAsk();
      when(() => ask.state).thenReturn(const AskQuestionIdle());
      when(
        () => ask.ask(any(), knownKycStatus: any(named: 'knownKycStatus')),
      ).thenAnswer((_) async {});
      getIt
        ..registerSingleton<BidRepository>(bids)
        ..registerSingleton<BidNegotiationRepository>(negotiations)
        ..registerFactory<AskQuestionCubit>(() => ask);

      final h = _Harness();
      await _pump(tester, h);
      await tester.tap(find.byKey(const Key('gp-send-parcel')));
      await tester.pumpAndSettle();
      expect(find.text('Colis b9'), findsOneWidget);
      expect(h.openedBid, isNull);

      GoRouter.of(tester.element(find.text('Colis b9'))).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('gp-message')));
      await tester.pumpAndSettle();
      expect(find.text('Colis b9'), findsOneWidget);
      verifyNever(
        () => ask.ask(any(), knownKycStatus: any(named: 'knownKycStatus')),
      );
    });
  });

  testWidgets('articles choisis : total au-dessus, « Choisir un trajet » en '
      'pleine largeur à 360 dp en anglais', (tester) async {
    useEnglish();
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_Harness().build());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gp-tab-Prices')));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Add: Téléphone'));
    await tester.pumpAndSettle();

    final button = tester.getSize(find.byKey(const Key('gp-choose-trip')));
    expect(button.width, greaterThan(300));
    expect(
      tester.getTopLeft(find.byKey(const Key('gp-selection-total'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('gp-choose-trip'))).dy),
    );
  });

  testWidgets('demande ouverte puis refermée : la sélection est vidée', (
    tester,
  ) async {
    await _pump(tester, _Harness());
    await _openTab(tester, 'Prix');
    await tester.tap(find.bySemanticsLabel('Ajouter : Téléphone'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gp-choose-trip')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demande ouverte'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('gp-choose-trip')), findsNothing);
    expect(find.byKey(const Key('gp-send-parcel')), findsOneWidget);
  });

  testWidgets('son propre profil : ses trajets s ouvrent comme les siens', (
    tester,
  ) async {
    await _pump(tester, _Harness(viewerId: _proId));
    final card = tester.widget<TravelerCard>(find.byType(TravelerCard).first);
    expect(card.isOwnAnnouncement, isTrue);
  });
}
