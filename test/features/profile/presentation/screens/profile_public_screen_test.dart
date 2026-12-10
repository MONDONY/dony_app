import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/services/block_events_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/presentation/widgets/store_place_card.dart';
import 'package:dony/features/profile/bloc/open_listings_cubit.dart';
import 'package:dony/features/profile/bloc/profile_public_bloc.dart';
import 'package:dony/features/profile/bloc/profile_public_event.dart';
import 'package:dony/features/profile/bloc/profile_public_state.dart';
import 'package:dony/features/profile/bloc/user_reviews_cubit.dart';
import 'package:dony/features/profile/data/models/open_listing.dart';
import 'package:dony/features/profile/data/models/profile_public_model.dart';
import 'package:dony/features/profile/presentation/screens/profile_public_screen.dart';
import 'package:dony/features/ratings/data/models/rating_summary.dart';
import 'package:dony/features/settings/bloc/blocked_users_bloc.dart';
import 'package:dony/features/settings/data/repositories/blocked_users_repository.dart';
import 'package:dony/features/subscriptions/bloc/traveler_subscribe_bloc.dart';
import 'package:dony/features/subscriptions/bloc/traveler_subscribe_event.dart';
import 'package:dony/features/subscriptions/bloc/traveler_subscribe_state.dart';
import 'package:dony/features/traveler_status/data/traveler_status.dart';
import 'package:dony/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/l10n_test_helpers.dart';
import '../../data/models/open_listing_test.dart' show requestJson, tripJson;

// ─── Mocks ───────────────────────────────────────────────────────────────────

class MockProfilePublicBloc
    extends MockBloc<ProfilePublicEvent, ProfilePublicState>
    implements ProfilePublicBloc {}

class MockTravelerSubscribeBloc
    extends MockBloc<TravelerSubscribeEvent, TravelerSubscribeState>
    implements TravelerSubscribeBloc {}

class MockBlockedUsersRepository extends Mock
    implements BlockedUsersRepository {}

class MockAnalyticsService extends Mock implements AnalyticsService {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockUserReviewsCubit extends Mock implements UserReviewsCubit {}

class MockOpenListingsCubit extends MockCubit<OpenListingsState>
    implements OpenListingsCubit {}

class FakeProfilePublicEvent extends Fake implements ProfilePublicEvent {}

class FakeTravelerSubscribeEvent extends Fake
    implements TravelerSubscribeEvent {}

class FakeAuthEvent extends Fake implements AuthEvent {}

// ─── Test data ───────────────────────────────────────────────────────────────

const _userId = 'user-1';
const _currentUserId = 'current-user-99';

const _profile = ProfilePublicModel(
  userId: _userId,
  displayName: 'Fatou Diallo',
  kycVerified: true,
  isProAccount: false,
  gpPro: false,
  completedBidsCount: 12,
  averageRating: 4.8,
  ratingCount: 7,
  memberSince: 'mars 2025',
  badges: ['Super Expéditeur'],
);

ProfilePublicModel profileWith({
  String? bio,
  List<String> languages = const [],
  List<StoreModel> stores = const [],
}) {
  return ProfilePublicModel(
    userId: _userId,
    displayName: 'Fatou Diallo',
    kycVerified: true,
    isProAccount: false,
    gpPro: false,
    completedBidsCount: 12,
    averageRating: 4.8,
    ratingCount: 7,
    memberSince: 'mars 2025',
    badges: const [],
    bio: bio,
    languages: languages,
    stores: stores,
  );
}

const _profileOneReview = ProfilePublicModel(
  userId: _userId,
  displayName: 'Fatou Diallo',
  kycVerified: false,
  isProAccount: false,
  gpPro: false,
  completedBidsCount: 3,
  averageRating: 4.5,
  ratingCount: 1,
  memberSince: 'mars 2025',
  badges: [],
);

const _profileTwelveReviews = ProfilePublicModel(
  userId: _userId,
  displayName: 'Fatou Diallo',
  kycVerified: false,
  isProAccount: false,
  gpPro: false,
  completedBidsCount: 3,
  averageRating: 4.5,
  ratingCount: 12,
  memberSince: 'mars 2025',
  badges: [],
);

final _ratingSummary = RatingSummary(
  averageRating: 4.8,
  ratingCount: 7,
  distribution: const {1: 0, 2: 0, 3: 0, 4: 2, 5: 5},
  ratings: [
    RatingItem(
      stars: 5,
      comment: 'Parfait !',
      createdAt: DateTime.utc(2026, 3),
      excluded: false,
      authorName: 'Moussa Koné',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
    ),
  ],
  page: 0,
  totalPages: 1,
);

// ─── Helper: minimal UserModel ────────────────────────────────────────────────

UserModel _fakeUser(String id) => UserModel(
  id: id,
  phoneNumber: '+33600000001',
  roles: const ['ROLE_SENDER'],
  kycStatus: 'APPROVED',
  status: 'ACTIVE',
);

// ─── Widget builders ──────────────────────────────────────────────────────────

/// Builds a full test app with all 3 blocs injected.
/// [screenUserId] is the userId passed to ProfilePublicScreen (the profile being viewed).
/// [authUserId] is the id of the logged-in user (from AuthBloc).
Widget _wrap(
  MockProfilePublicBloc profileBloc, {
  MockTravelerSubscribeBloc? subscribeBloc,
  MockAuthBloc? authBloc,
  OpenListingsCubit? listings,
  String? screenUserId = _userId,
  String authUserId = _currentUserId,
}) {
  // Only create default mocks when the caller didn't provide one.
  // When the caller provides their own bloc, they are responsible for stubbing
  // .state and .stream — don't override them here.
  final MockTravelerSubscribeBloc subBloc;
  if (subscribeBloc != null) {
    subBloc = subscribeBloc;
  } else {
    // Statut déjà chargé : le bouton apparaît sur tout profil d'un autre, un
    // état initial (spinner infini) bloquerait les pumpAndSettle.
    const ready = TravelerSubscribeState(status: TravelerSubscribeStatus.ready);
    subBloc = MockTravelerSubscribeBloc();
    when(() => subBloc.state).thenReturn(ready);
    when(() => subBloc.stream).thenAnswer((_) => Stream.value(ready));
  }

  final MockAuthBloc aBloc;
  if (authBloc != null) {
    aBloc = authBloc;
  } else {
    aBloc = MockAuthBloc();
    when(
      () => aBloc.state,
    ).thenReturn(AuthAuthenticated(_fakeUser(authUserId)));
    when(
      () => aBloc.stream,
    ).thenAnswer((_) => Stream.value(AuthAuthenticated(_fakeUser(authUserId))));
  }

  return MultiBlocProvider(
    providers: [
      BlocProvider<ProfilePublicBloc>.value(value: profileBloc),
      BlocProvider<TravelerSubscribeBloc>.value(value: subBloc),
      BlocProvider<AuthBloc>.value(value: aBloc),
      if (listings != null)
        BlocProvider<OpenListingsCubit>.value(value: listings),
    ],
    child: MaterialApp.router(
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => ProfilePublicScreen(userId: screenUserId),
          ),
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('Accueil')),
          ),
          GoRoute(
            path: '/profile/reviews',
            builder: (_, _) => const Scaffold(body: Text('Reviews')),
          ),
          GoRoute(
            path: '/settings/report-incident',
            builder: (_, state) {
              final extra = state.extra as Map<String, dynamic>?;
              return Scaffold(body: Text('Reported: ${extra?['targetId']}'));
            },
          ),
        ],
      ),
    ),
  );
}

Widget _wrapLoaded({
  required ProfilePublicModel profile,
  MockTravelerSubscribeBloc? subscribeBloc,
  MockAuthBloc? authBloc,
  OpenListingsCubit? listings,
  String? screenUserId = _userId,
  String authUserId = _currentUserId,
}) {
  final bloc = MockProfilePublicBloc();
  final loadedState = ProfilePublicLoaded(
    profile: profile,
    recentRatings: _ratingSummary,
  );
  when(() => bloc.state).thenReturn(loadedState);
  when(() => bloc.stream).thenAnswer((_) => Stream.value(loadedState));
  return _wrap(
    bloc,
    subscribeBloc: subscribeBloc,
    authBloc: authBloc,
    listings: listings,
    screenUserId: screenUserId,
    authUserId: authUserId,
  );
}

MockOpenListingsCubit _listingsCubit() {
  final cubit = MockOpenListingsCubit();
  final loaded = OpenListingsLoaded(
    items: [
      OpenListing.fromJson({
        'kind': 'REQUEST',
        'publishedAt': DateTime.now().toUtc().toIso8601String(),
        'request': requestJson(),
      })!,
      OpenListing.fromJson({
        'kind': 'TRIP',
        'publishedAt': DateTime.now().toUtc().toIso8601String(),
        'trip': tripJson(),
      })!,
    ],
  );
  when(() => cubit.state).thenReturn(loaded);
  when(() => cubit.stream).thenAnswer((_) => Stream.value(loaded));
  return cubit;
}

// ─── Tests ────────────────────────────────────────────────────────────────────

void main() {
  late MockProfilePublicBloc bloc;

  setUpAll(() {
    registerFallbackValue(FakeProfilePublicEvent());
    registerFallbackValue(FakeTravelerSubscribeEvent());
    registerFallbackValue(FakeAuthEvent());
  });

  setUp(() {
    bloc = MockProfilePublicBloc();
    when(() => bloc.state).thenReturn(const ProfilePublicInitial());
  });

  // ── 1. Loading ────────────────────────────────────────────────────────────

  testWidgets('shows skeleton when loading', (tester) async {
    when(() => bloc.state).thenReturn(const ProfilePublicLoading());

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(DonyDetailSkeleton), findsOneWidget);
  });

  // ── 2. Title — contextual ─────────────────────────────────────────────────

  testWidgets('title is "Ce que les autres voient" when viewing own profile', (
    tester,
  ) async {
    // screenUserId == authUserId → own profile
    when(() => bloc.state).thenReturn(const ProfilePublicLoading());

    await tester.pumpWidget(
      _wrap(
        bloc,
        authUserId: _userId, // same → own profile
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Ce que les autres voient'), findsOneWidget);
  });

  testWidgets('title is displayName when viewing another user (loaded)', (
    tester,
  ) async {
    // Profile with displayName 'abou D.' viewed by a different user
    const otherProfile = ProfilePublicModel(
      userId: _userId,
      displayName: 'abou D.',
      kycVerified: false,
      isProAccount: false,
      gpPro: false,
      completedBidsCount: 5,
      averageRating: 0,
      ratingCount: 0,
      memberSince: 'janv. 2025',
      badges: [],
    );
    const loadedState = ProfilePublicLoaded(
      profile: otherProfile,
      recentRatings: RatingSummary(
        averageRating: 0,
        ratingCount: 0,
        distribution: {1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
        ratings: [],
        page: 0,
        totalPages: 0,
      ),
    );
    when(() => bloc.state).thenReturn(loadedState);
    when(() => bloc.stream).thenAnswer((_) => Stream.value(loadedState));

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('abou D.'), findsWidgets); // in app bar
  });

  testWidgets('GP Pro et Compte PRO : deux badges distincts', (tester) async {
    const proProfile = ProfilePublicModel(
      userId: _userId,
      displayName: 'Oumar D.',
      kycVerified: false,
      isProAccount: true,
      gpPro: true,
      completedBidsCount: 5,
      averageRating: 0,
      ratingCount: 0,
      memberSince: 'janv. 2025',
      badges: [],
    );
    const loadedState = ProfilePublicLoaded(
      profile: proProfile,
      recentRatings: RatingSummary(
        averageRating: 0,
        ratingCount: 0,
        distribution: {1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
        ratings: [],
        page: 0,
        totalPages: 0,
      ),
    );
    when(() => bloc.state).thenReturn(loadedState);
    when(() => bloc.stream).thenAnswer((_) => Stream.value(loadedState));

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(GpProBadge), findsOneWidget);
    expect(find.text('GP Pro'), findsOneWidget);
    expect(find.text('PRO'), findsOneWidget);
  });

  testWidgets('pas de badge GP Pro quand gpPro est faux', (tester) async {
    const loadedState = ProfilePublicLoaded(
      profile: _profile,
      recentRatings: RatingSummary(
        averageRating: 0,
        ratingCount: 0,
        distribution: {1: 0, 2: 0, 3: 0, 4: 0, 5: 0},
        ratings: [],
        page: 0,
        totalPages: 0,
      ),
    );
    when(() => bloc.state).thenReturn(loadedState);
    when(() => bloc.stream).thenAnswer((_) => Stream.value(loadedState));

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(GpProBadge), findsNothing);
  });

  testWidgets('title is "Profil" when viewing another user while loading', (
    tester,
  ) async {
    when(() => bloc.state).thenReturn(const ProfilePublicLoading());

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Profil'), findsOneWidget);
  });

  // ── 3. Display name ───────────────────────────────────────────────────────

  testWidgets('shows displayName when loaded', (tester) async {
    when(() => bloc.state).thenReturn(
      ProfilePublicLoaded(profile: _profile, recentRatings: _ratingSummary),
    );

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump(const Duration(milliseconds: 600));

    // displayName appears in the hero band; when viewing another user it also
    // appears in the app bar title — so we just verify it is present.
    expect(find.text('Fatou Diallo'), findsWidgets);
  });

  // FLUTTER-8D : la vignette de 64 px ne laissait pas voir le visage.
  testWidgets('photo de profil : un toucher l\'ouvre en grand, zoomable', (
    tester,
  ) async {
    const withPhoto = ProfilePublicModel(
      userId: _userId,
      displayName: 'Fatou Diallo',
      kycVerified: true,
      isProAccount: false,
      gpPro: false,
      completedBidsCount: 12,
      averageRating: 4.8,
      ratingCount: 7,
      memberSince: 'mars 2025',
      badges: [],
      avatarUrl: 'https://cdn.example.com/avatars/fatou.jpg',
    );
    await tester.pumpWidget(_wrapLoaded(profile: withPhoto));
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.properties.button == true &&
            w.properties.label == 'Voir la photo de profil',
      ),
      findsOneWidget,
    );
    expect(find.byType(InteractiveViewer), findsNothing);

    await tester.tap(find.byKey(const Key('profile-public-avatar')));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(InteractiveViewer), findsOneWidget);
  });

  testWidgets('sans photo : initiales, rien à agrandir', (tester) async {
    await tester.pumpWidget(_wrapLoaded(profile: _profile));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byKey(const Key('profile-public-avatar')), findsNothing);
    expect(find.text('FD'), findsOneWidget);
  });

  // FLUTTER-4H : vérifications et pays de résidence.
  testWidgets('section Vérifications : téléphone, e-mail, pièce d\'identité', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      _wrapLoaded(
        profile: const ProfilePublicModel(
          userId: _userId,
          displayName: 'Fatou Diallo',
          kycVerified: true,
          isProAccount: false,
          gpPro: false,
          completedBidsCount: 12,
          averageRating: 4.8,
          ratingCount: 7,
          memberSince: 'mars 2025',
          badges: [],
          phoneVerified: true,
          residenceCountry: 'FR',
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byKey(const Key('profile-verifications')), findsOneWidget);
    expect(find.text('Numéro de téléphone'), findsOneWidget);
    expect(find.text('Adresse e-mail'), findsOneWidget);
    expect(find.text("Pièce d'identité"), findsOneWidget);
    // Téléphone et identité vérifiés, e-mail non.
    expect(find.text('Non vérifié'), findsOneWidget);
    expect(find.text('Réside en France'), findsOneWidget);
  });

  testWidgets('téléphone vérifié par Yadony : libellé dédié', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      _wrapLoaded(
        profile: const ProfilePublicModel(
          userId: _userId,
          displayName: 'Fatou Diallo',
          kycVerified: false,
          isProAccount: false,
          gpPro: false,
          completedBidsCount: 0,
          averageRating: 0,
          ratingCount: 0,
          memberSince: 'mars 2025',
          badges: [],
          phoneYadonyVerified: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Vérifié par Yadony'), findsOneWidget);
    // Autre pastille que le SMS : bouclier bleu, pas coche verte.
    final icons = tester.widgetList<DonyIcon>(find.byType(DonyIcon));
    final shield = icons.where((i) => i.name == 'shield-check');
    expect(shield, hasLength(1));
    final context = tester.element(find.text('Vérifié par Yadony'));
    final cs = Theme.of(context).colorScheme;
    expect(shield.single.color, cs.info);
    expect(shield.single.color, isNot(cs.success));
    expect(
      tester.widget<Text>(find.text('Vérifié par Yadony')).style?.color,
      cs.info,
    );
  });

  testWidgets('dernière connexion et temps de réponse mesuré (4H partie 2)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      _wrapLoaded(
        profile: const ProfilePublicModel(
          userId: _userId,
          displayName: 'Fatou Diallo',
          kycVerified: true,
          isProAccount: false,
          gpPro: false,
          completedBidsCount: 12,
          averageRating: 4.8,
          ratingCount: 7,
          memberSince: 'mars 2025',
          badges: [],
          measuredResponseMinutes: 130,
          lastSeenDaysAgo: 1,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Actif hier'), findsOneWidget);
    expect(find.byKey(const Key('profile-response-time')), findsOneWidget);
    expect(find.text('3 h'), findsOneWidget);
    expect(find.text('Réponse'), findsOneWidget);
  });

  testWidgets('sans mesure ni dernière connexion : rien d\'inventé', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_wrapLoaded(profile: _profile));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byKey(const Key('profile-last-seen')), findsNothing);
    expect(find.byKey(const Key('profile-response-time')), findsNothing);
  });

  // La fiabilité n'est plus publique : même si un ancien back renvoie encore
  // `reliabilityPercent`, rien ne s'affiche.
  testWidgets('ignore_legacy_reliability_percent : aucun taux affiché', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    final legacy = ProfilePublicModel.fromJson({
      'userId': _userId,
      'displayName': 'Fatou Diallo',
      'reliabilityPercent': 96,
    });
    await tester.pumpWidget(_wrapLoaded(profile: legacy));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byKey(const Key('profile-reliability-label')), findsNothing);
    expect(find.byKey(const Key('sender-reliability-label')), findsNothing);
    expect(find.textContaining('Fiabilité'), findsNothing);
    expect(find.textContaining('annulation'), findsNothing);
  });

  test('libellés : dernière connexion au jour près, réponse arrondie', () {
    final l = lookupAppLocalizations(const Locale('fr'));
    // FLUTTER-EV : « Actif », pas « Vu » (qui laissait croire que la
    // personne avait vu le message ou le profil).
    expect(lastSeenLabel(l, 0), "Actif aujourd'hui");
    expect(lastSeenLabel(l, 1), 'Actif hier');
    expect(lastSeenLabel(l, 12), 'Actif il y a 12 jours');
    expect(lastSeenLabel(l, 45), "Actif il y a plus d'un mois");
    expect(responseTimeLabel(l, 20), '< 1 h');
    expect(responseTimeLabel(l, 61), '2 h');
    expect(responseTimeLabel(l, 60 * 30), '2 j');
  });

  test('libellés de dernière connexion en anglais', () {
    final l = lookupAppLocalizations(const Locale('en'));
    expect(lastSeenLabel(l, 0), 'Active today');
    expect(lastSeenLabel(l, 1), 'Active yesterday');
    expect(lastSeenLabel(l, 12), 'Active 12 days ago');
    expect(lastSeenLabel(l, 45), 'Active over a month ago');
  });

  testWidgets('pas de pays de résidence sans consentement', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_wrapLoaded(profile: _profile));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byKey(const Key('profile-residence-country')), findsNothing);
  });

  testWidgets('hero sans dégradé : initiales sur un aplat terre cuite pâle', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapLoaded(profile: _profile));
    await tester.pump(const Duration(milliseconds: 600));

    // Le bouton « S'abonner » (présent sur tout profil d'un autre) relève du
    // design system : seul le contenu de l'écran est visé ici.
    final buttonContainers = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(DonyButton),
            matching: find.byType(Container),
          ),
        )
        .toSet();
    final containers = tester
        .widgetList<Container>(find.byType(Container))
        .where((c) => !buttonContainers.contains(c));
    final hasGradient = containers.any((c) {
      final decoration = c.decoration;
      return decoration is BoxDecoration && decoration.gradient != null;
    });
    expect(hasGradient, isFalse);

    // Sans photo, les initiales reposent sur une couleur unie.
    final initials = tester.widget<Container>(
      find
          .ancestor(of: find.text('FD'), matching: find.byType(Container))
          .first,
    );
    final decoration = initials.decoration! as BoxDecoration;
    expect(decoration.color, DonyColors.terra50);
    expect(decoration.gradient, isNull);
  });

  testWidgets('no sticky bar container above the scroll area', (tester) async {
    final subBloc = MockTravelerSubscribeBloc();
    const subState = TravelerSubscribeState(
      status: TravelerSubscribeStatus.ready,
    );
    when(() => subBloc.state).thenReturn(subState);
    when(() => subBloc.stream).thenAnswer((_) => Stream.value(subState));

    await tester.pumpWidget(
      _wrapLoaded(profile: _profile, subscribeBloc: subBloc),
    );
    await tester.pump(const Duration(milliseconds: 600));

    // The Scaffold body must be the loaded content directly — no
    // Column([Expanded(body), stickyBar]) wrapper anymore — and the
    // scrollable content (CustomScrollView) is present in the tree.
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.body, isNot(isA<Column>()));
    expect(find.byType(CustomScrollView), findsOneWidget);
  });

  // ── 4. KYC badge ─────────────────────────────────────────────────────────

  testWidgets('shows KYC badge when verified', (tester) async {
    when(() => bloc.state).thenReturn(
      ProfilePublicLoaded(profile: _profile, recentRatings: _ratingSummary),
    );

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('✓ Vérifié'), findsOneWidget);
  });

  // ── 5. Error + retry ──────────────────────────────────────────────────────

  testWidgets('shows retry button on error', (tester) async {
    when(() => bloc.state).thenReturn(
      const ProfilePublicError(error: NetworkException('Serveur indisponible')),
    );

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Réessayer'), findsOneWidget);
  });

  testWidgets('retry button dispatches ProfilePublicRequested', (tester) async {
    when(() => bloc.state).thenReturn(
      const ProfilePublicError(error: NetworkException('Serveur indisponible')),
    );

    await tester.pumpWidget(_wrap(bloc));
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text('Réessayer'));
    verify(() => bloc.add(any(that: isA<ProfilePublicRequested>()))).called(1);
  });

  testWidgets(
    'anglais : erreur réseau affiche le texte du catalogue, jamais le '
    'message brut',
    (tester) async {
      useEnglish();
      when(() => bloc.state).thenReturn(
        const ProfilePublicError(
          error: NetworkException('raw technical detail'),
        ),
      );

      await tester.pumpWidget(_wrap(bloc));
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.text('Something went wrong. Check your connection and try again.'),
        findsOneWidget,
      );
      expect(find.text('raw technical detail'), findsNothing);
    },
  );

  // ── 6. À propos + langues ─────────────────────────────────────────────────

  testWidgets('profil public affiche À propos + langues si présents', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapLoaded(
        profile: profileWith(bio: 'Hello', languages: ['FR']),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('À propos', skipOffstage: false), findsOneWidget);
    expect(find.text('Hello', skipOffstage: false), findsOneWidget);
    expect(find.text('Langues', skipOffstage: false), findsOneWidget);
  });

  testWidgets('profil public masque À propos/langues si absents', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapLoaded(profile: profileWith()));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('À propos', skipOffstage: false), findsNothing);
    expect(find.text('Langues', skipOffstage: false), findsNothing);
  });

  group('magasins de la société', () {
    const stores = [
      StoreModel(
        id: 's1',
        name: 'Boutique Paris 10',
        addressLabel: '5 rue du Faubourg, 75010 Paris',
        lat: 48.87,
        lng: 2.36,
        openNow: true,
        nextChangeLabel: "jusqu'à 19h",
        // Même si un téléphone arrivait jusqu'ici, il n'est jamais montré.
        phoneE164: '+33142000000',
      ),
      StoreModel(
        id: 's2',
        name: 'Boutique Bamako',
        addressLabel: 'ACI 2000, Bamako',
        lat: 12.63,
        lng: -8.0,
        nextChangeLabel: 'ouvre lundi, 9h',
      ),
    ];

    testWidgets('profile_public_shows_stores_section_without_phone', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapLoaded(profile: profileWith(stores: stores)),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Magasins', skipOffstage: false), findsOneWidget);
      expect(
        find.byType(StorePlaceCard, skipOffstage: false),
        findsNWidgets(2),
      );
      expect(
        find.text('Boutique Paris 10', skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text("Ouvert · jusqu'à 19h", skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text('Fermé · ouvre lundi, 9h', skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('store-place-route'), skipOffstage: false),
        findsNWidgets(2),
      );
      expect(
        find.text(
          "Le téléphone d'un magasin apparaît dans la fiche de votre colis, "
          'une fois votre envoi confirmé.',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      // Jamais de téléphone sur le profil public.
      expect(
        find.byKey(const Key('store-place-call'), skipOffstage: false),
        findsNothing,
      );
      expect(find.text('Appeler', skipOffstage: false), findsNothing);
      expect(find.textContaining('+33', skipOffstage: false), findsNothing);
    });

    testWidgets('profile_public_unchanged_without_stores', (tester) async {
      await tester.pumpWidget(_wrapLoaded(profile: profileWith()));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Magasins', skipOffstage: false), findsNothing);
      expect(find.byType(StorePlaceCard, skipOffstage: false), findsNothing);
      expect(
        find.textContaining('Le téléphone d\'un magasin', skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('anglais : STORES et Directions', (tester) async {
      useEnglish();
      await tester.pumpWidget(
        _wrapLoaded(profile: profileWith(stores: stores)),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Stores', skipOffstage: false), findsOneWidget);
      expect(find.text('Directions', skipOffstage: false), findsNWidgets(2));
      expect(
        find.text(
          "A store's phone number appears on your parcel page, once your "
          'shipment is confirmed.',
          skipOffstage: false,
        ),
        findsOneWidget,
      );
    });
  });

  testWidgets(
    'le mode de transport a quitté la fiche publique : il appartenait au '
    'profil, pas au trajet, et n\'apprenait rien sur le voyageur',
    (tester) async {
      await tester.pumpWidget(
        _wrapLoaded(profile: profileWith(languages: ['FR'])),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Transport', skipOffstage: false), findsNothing);
      expect(find.text('Langues', skipOffstage: false), findsOneWidget);
    },
  );

  testWidgets('anglais : les langues parlées du profil public sont traduites', (
    tester,
  ) async {
    useEnglish();
    await tester.pumpWidget(
      _wrapLoaded(
        profile: profileWith(languages: ['Français', 'Anglais', 'Wolof']),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('French', skipOffstage: false), findsOneWidget);
    expect(find.text('English', skipOffstage: false), findsOneWidget);
    expect(find.text('Wolof', skipOffstage: false), findsOneWidget);
    expect(find.text('Français', skipOffstage: false), findsNothing);
  });

  // ── 7. Stats row: 2 cols, no "Répond en" / "Membre depuis" stat ──────────

  testWidgets('stats row shows Note and Livraisons only (2 columns)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapLoaded(profile: _profile));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Note', skipOffstage: false), findsOneWidget);
    expect(find.text('Livraisons', skipOffstage: false), findsOneWidget);
    expect(find.text('Répond en', skipOffstage: false), findsNothing);
    expect(find.text('Membre depuis', skipOffstage: false), findsNothing);
  });

  // ── 8. Enriched reviews: author name + corridor ───────────────────────────

  testWidgets('review card shows author name', (tester) async {
    await tester.pumpWidget(_wrapLoaded(profile: _profile));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Moussa Koné', skipOffstage: false), findsOneWidget);
  });

  testWidgets('review card shows corridor chip when both cities present', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapLoaded(profile: _profile));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Paris → Dakar', skipOffstage: false), findsOneWidget);
  });

  testWidgets('review card shows fallback author name when null', (
    tester,
  ) async {
    final summaryNoAuthor = RatingSummary(
      averageRating: 4.0,
      ratingCount: 1,
      distribution: const {1: 0, 2: 0, 3: 0, 4: 1, 5: 0},
      ratings: [
        RatingItem(
          stars: 4,
          createdAt: DateTime.utc(2026),
          excluded: false,
          // authorName is null — fallback to "Utilisateur"
        ),
      ],
      page: 0,
      totalPages: 1,
    );
    final b = MockProfilePublicBloc();
    when(() => b.state).thenReturn(
      ProfilePublicLoaded(profile: _profile, recentRatings: summaryNoAuthor),
    );
    await tester.pumpWidget(_wrap(b));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Utilisateur', skipOffstage: false), findsOneWidget);
  });

  testWidgets('review card hides corridor chip when cities absent', (
    tester,
  ) async {
    final summaryNoCorridor = RatingSummary(
      averageRating: 5.0,
      ratingCount: 1,
      distribution: const {1: 0, 2: 0, 3: 0, 4: 0, 5: 1},
      ratings: [
        RatingItem(
          stars: 5,
          createdAt: DateTime.utc(2026, 2),
          excluded: false,
          authorName: 'Jean Paul',
          // no departure/arrival
        ),
      ],
      page: 0,
      totalPages: 1,
    );
    final b = MockProfilePublicBloc();
    when(() => b.state).thenReturn(
      ProfilePublicLoaded(profile: _profile, recentRatings: summaryNoCorridor),
    );
    await tester.pumpWidget(_wrap(b));
    await tester.pump(const Duration(milliseconds: 600));

    // Corridor text "→" should not appear
    expect(find.textContaining('→', skipOffstage: false), findsNothing);
  });

  // ── 9. Subscribe action — compact, in-hero ────────────────────────────────

  // Sentry FLUTTER-DB : le bouton dépend du seul profil consulté, plus d'un
  // drapeau de l'écran appelant. Tout profil qui n'est pas le mien l'affiche.

  MockTravelerSubscribeBloc readySubBloc() {
    final subBloc = MockTravelerSubscribeBloc();
    const subState = TravelerSubscribeState(
      status: TravelerSubscribeStatus.ready,
    );
    when(() => subBloc.state).thenReturn(subState);
    when(() => subBloc.stream).thenAnswer((_) => Stream.value(subState));
    return subBloc;
  }

  List<LoadSubscribeStatus> loadCalls(MockTravelerSubscribeBloc subBloc) {
    final calls = verify(
      () => subBloc.add(captureAny()),
    ).captured.whereType<LoadSubscribeStatus>().toList();
    return calls;
  }

  testWidgets(
    "profil d'un autre ouvert sans drapeau (chat, fil, réception) → bouton",
    (tester) async {
      final subBloc = readySubBloc();

      // Les appelants ne passent plus qu'un userId, comme l'en-tête du chat.
      await tester.pumpWidget(
        _wrapLoaded(profile: _profile, subscribeBloc: subBloc),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text("S'abonner"), findsOneWidget);
      final calls = loadCalls(subBloc);
      expect(calls, hasLength(1));
      expect(calls.single.travelerId, _userId);
    },
  );

  testWidgets('mon profil (id égal à mon id) → ni bouton ni chargement', (
    tester,
  ) async {
    final subBloc = readySubBloc();

    await tester.pumpWidget(
      _wrapLoaded(
        profile: _profile,
        subscribeBloc: subBloc,
        authUserId: _userId, // same → own profile
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text("S'abonner"), findsNothing);
    expect(find.text('Abonné'), findsNothing);
    verifyNever(() => subBloc.add(any()));
  });

  testWidgets('mon profil (userId null) → ni bouton ni chargement', (
    tester,
  ) async {
    final subBloc = readySubBloc();

    await tester.pumpWidget(
      _wrapLoaded(
        profile: _profile,
        subscribeBloc: subBloc,
        screenUserId: null,
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text("S'abonner"), findsNothing);
    verifyNever(() => subBloc.add(any()));
  });

  testWidgets(
    'utilisateur courant inconnu : statut chargé une fois le profil reçu',
    (tester) async {
      final subBloc = readySubBloc();
      final authBloc = MockAuthBloc();
      when(() => authBloc.state).thenReturn(const AuthInitial());
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => Stream.value(const AuthInitial()));

      final profileBloc = MockProfilePublicBloc();
      final loaded = ProfilePublicLoaded(
        profile: _profile,
        recentRatings: _ratingSummary,
      );
      whenListen(
        profileBloc,
        Stream.fromIterable([loaded]),
        initialState: const ProfilePublicLoading(),
      );

      await tester.pumpWidget(
        _wrap(profileBloc, subscribeBloc: subBloc, authBloc: authBloc),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text("S'abonner"), findsOneWidget);
      final calls = loadCalls(subBloc);
      expect(calls, hasLength(1));
      expect(calls.single.travelerId, _userId);
    },
  );

  testWidgets(
    'utilisateur courant inconnu, profil en chargement : rien avant le profil',
    (tester) async {
      final subBloc = readySubBloc();
      final authBloc = MockAuthBloc();
      when(() => authBloc.state).thenReturn(const AuthInitial());
      when(
        () => authBloc.stream,
      ).thenAnswer((_) => Stream.value(const AuthInitial()));

      final profileBloc = MockProfilePublicBloc();
      when(() => profileBloc.state).thenReturn(const ProfilePublicLoading());
      when(() => profileBloc.stream).thenAnswer((_) => const Stream.empty());

      await tester.pumpWidget(
        _wrap(profileBloc, subscribeBloc: subBloc, authBloc: authBloc),
      );
      await tester.pump(const Duration(milliseconds: 600));

      verifyNever(() => subBloc.add(any()));
    },
  );

  testWidgets('le statut n\'est chargé qu\'une fois (init puis profil reçu)', (
    tester,
  ) async {
    final subBloc = readySubBloc();
    final profileBloc = MockProfilePublicBloc();
    final loaded = ProfilePublicLoaded(
      profile: _profile,
      recentRatings: _ratingSummary,
    );
    whenListen(
      profileBloc,
      Stream.fromIterable([loaded]),
      initialState: const ProfilePublicLoading(),
    );

    await tester.pumpWidget(_wrap(profileBloc, subscribeBloc: subBloc));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(loadCalls(subBloc), hasLength(1));
  });

  testWidgets('shows "Abonné" + bell icon when already subscribed', (
    tester,
  ) async {
    final subBloc = MockTravelerSubscribeBloc();
    const subState = TravelerSubscribeState(
      status: TravelerSubscribeStatus.ready,
      subscribed: true,
      pushEnabled: true,
    );
    when(() => subBloc.state).thenReturn(subState);
    when(() => subBloc.stream).thenAnswer((_) => Stream.value(subState));

    await tester.pumpWidget(
      _wrapLoaded(profile: _profile, subscribeBloc: subBloc),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Abonné'), findsOneWidget);
    expect(find.text("S'abonner"), findsNothing);
    expect(find.byTooltip('Désactiver les notifications'), findsOneWidget);
  });

  testWidgets('tapping subscribe dispatches SubscribePressed', (tester) async {
    final subBloc = MockTravelerSubscribeBloc();
    const subState = TravelerSubscribeState(
      status: TravelerSubscribeStatus.ready,
    );
    when(() => subBloc.state).thenReturn(subState);
    when(() => subBloc.stream).thenAnswer((_) => Stream.value(subState));

    await tester.pumpWidget(
      _wrapLoaded(profile: _profile, subscribeBloc: subBloc),
    );
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text("S'abonner"));
    verify(() => subBloc.add(const SubscribePressed())).called(1);
  });

  testWidgets('tapping bell dispatches TogglePushPressed(!pushEnabled)', (
    tester,
  ) async {
    final subBloc = MockTravelerSubscribeBloc();
    const subState = TravelerSubscribeState(
      status: TravelerSubscribeStatus.ready,
      subscribed: true,
      pushEnabled: true,
    );
    when(() => subBloc.state).thenReturn(subState);
    when(() => subBloc.stream).thenAnswer((_) => Stream.value(subState));

    await tester.pumpWidget(
      _wrapLoaded(profile: _profile, subscribeBloc: subBloc),
    );
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.byTooltip('Désactiver les notifications'));

    // TogglePushPressed doesn't implement ==, capture and verify the field.
    final captured = verify(() => subBloc.add(captureAny())).captured;
    final toggle = captured.whereType<TogglePushPressed>().toList();
    expect(toggle, hasLength(1));
    expect(toggle.single.enabled, isFalse);
  });

  testWidgets(
    'tapping "Abonné" opens confirm dialog, confirming unsubscribes',
    (tester) async {
      final subBloc = MockTravelerSubscribeBloc();
      const subState = TravelerSubscribeState(
        status: TravelerSubscribeStatus.ready,
        subscribed: true,
      );
      when(() => subBloc.state).thenReturn(subState);
      when(() => subBloc.stream).thenAnswer((_) => Stream.value(subState));

      await tester.pumpWidget(
        _wrapLoaded(profile: _profile, subscribeBloc: subBloc),
      );
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.text('Abonné'));
      await tester.pumpAndSettle();

      expect(find.text('Se désabonner ?'), findsOneWidget);

      await tester.tap(find.text('Se désabonner'));
      await tester.pumpAndSettle();

      verify(() => subBloc.add(const UnsubscribePressed())).called(1);
    },
  );

  // ── 10. Menu ⋯ : Signaler + Bloquer ───────────────────────────────────────

  testWidgets('menu ⋯ absent when viewing own profile', (tester) async {
    await tester.pumpWidget(
      _wrapLoaded(
        profile: _profile,
        authUserId: _userId, // own profile
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byTooltip("Plus d'options"), findsNothing);
  });

  testWidgets(
    'menu ⋯ présent, « Signaler » navigue vers report-incident avec la cible user',
    (tester) async {
      await tester.pumpWidget(_wrapLoaded(profile: _profile));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byTooltip("Plus d'options"), findsOneWidget);

      await tester.tap(find.byTooltip("Plus d'options"));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Signaler Fatou Diallo'));
      await tester.pumpAndSettle();

      expect(find.text('Reported: user-1'), findsOneWidget);
    },
  );

  testWidgets(
    'Signaler et Bloquer sont regroupés dans le même menu ⋯, pas deux icônes',
    (tester) async {
      await tester.pumpWidget(_wrapLoaded(profile: _profile));
      await tester.pump(const Duration(milliseconds: 600));

      // Une seule affordance dans l'app bar, aucune icône « Signaler » isolée.
      expect(find.byTooltip('Signaler'), findsNothing);

      await tester.tap(find.byTooltip("Plus d'options"));
      await tester.pumpAndSettle();

      expect(find.text('Signaler Fatou Diallo'), findsOneWidget);
      expect(find.text('Bloquer Fatou Diallo'), findsOneWidget);
    },
  );

  testWidgets('après un blocage réussi, on quitte la page du profil', (
    tester,
  ) async {
    final repo = MockBlockedUsersRepository();
    final analytics = MockAnalyticsService();
    final blockEvents = BlockEventsService();
    when(() => repo.blockUser(any())).thenAnswer((_) async {});
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    if (getIt.isRegistered<BlockedUsersBloc>()) {
      getIt.unregister<BlockedUsersBloc>();
    }
    getIt.registerFactory<BlockedUsersBloc>(
      () => BlockedUsersBloc(repo, analytics, blockEvents),
    );
    addTearDown(() async {
      if (getIt.isRegistered<BlockedUsersBloc>()) {
        getIt.unregister<BlockedUsersBloc>();
      }
      await blockEvents.dispose();
    });

    await tester.pumpWidget(_wrapLoaded(profile: _profile));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byTooltip("Plus d'options"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bloquer Fatou Diallo'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Bloquer'));
    await tester.pumpAndSettle();

    verify(() => repo.blockUser('user-1')).called(1);
    expect(find.text('Accueil'), findsOneWidget);
    expect(find.byType(ProfilePublicScreen), findsNothing);
  });

  testWidgets('« Bloquer » est absent du menu ⋯ sur son propre profil', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapLoaded(
        profile: _profile,
        authUserId: _userId, // own profile
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byTooltip("Plus d'options"), findsNothing);
    expect(find.text('Bloquer Fatou Diallo'), findsNothing);
  });

  testWidgets(
    'profil pas encore chargé : « Signaler » reste, « Bloquer » attend le nom',
    (tester) async {
      // Sans displayName, « Bloquer X » n'a pas de sujet à nommer : on
      // n'affiche pas une action destructive anonyme.
      when(() => bloc.state).thenReturn(const ProfilePublicLoading());

      await tester.pumpWidget(_wrap(bloc));
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.byTooltip("Plus d'options"));
      // Pas de pumpAndSettle ici : le squelette de chargement fait tourner un
      // shimmer en boucle, l'arbre ne se stabilise jamais.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Signaler'), findsOneWidget);
      expect(find.textContaining('Bloquer'), findsNothing);
    },
  );

  // ── 11. Coverage — avatar network image + contact/availability section ──────

  testWidgets(
    'shows hero avatar, review avatar and disponibilité section when data present',
    (tester) async {
      const profileWithAvatarAndContact = ProfilePublicModel(
        userId: _userId,
        displayName: 'Fatou Diallo',
        avatarUrl: 'https://example.com/avatar.jpg',
        kycVerified: true,
        isProAccount: false,
        gpPro: false,
        completedBidsCount: 12,
        averageRating: 4.8,
        ratingCount: 7,
        memberSince: 'mars 2025',
        badges: [],
        contactMode: 'both',
        responseDelayHours: 5,
      );
      final summaryWithAuthorAvatar = RatingSummary(
        averageRating: 4.8,
        ratingCount: 7,
        distribution: const {1: 0, 2: 0, 3: 0, 4: 2, 5: 5},
        ratings: [
          RatingItem(
            stars: 5,
            comment: 'Parfait !',
            createdAt: DateTime.utc(2026, 3),
            excluded: false,
            authorName: 'Moussa Koné',
            authorAvatarUrl: 'https://example.com/author.jpg',
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
          ),
        ],
        page: 0,
        totalPages: 1,
      );
      final b = MockProfilePublicBloc();
      final loadedState = ProfilePublicLoaded(
        profile: profileWithAvatarAndContact,
        recentRatings: summaryWithAuthorAvatar,
      );
      when(() => b.state).thenReturn(loadedState);
      when(() => b.stream).thenAnswer((_) => Stream.value(loadedState));

      await tester.pumpWidget(_wrap(b));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(Image), findsWidgets);
      expect(find.text('Disponibilité', skipOffstage: false), findsOneWidget);
      expect(find.text('Appel & message', skipOffstage: false), findsOneWidget);
      expect(find.text('Répond en < 5h', skipOffstage: false), findsOneWidget);
    },
  );

  testWidgets('disponibilité section shows call-only and message-only labels', (
    tester,
  ) async {
    for (final entry in {
      'call': 'Joignable par appel',
      'message': 'Joignable par message',
    }.entries) {
      final profile = ProfilePublicModel(
        userId: _userId,
        displayName: 'Fatou Diallo',
        kycVerified: true,
        isProAccount: false,
        gpPro: false,
        completedBidsCount: 12,
        averageRating: 4.8,
        ratingCount: 7,
        memberSince: 'mars 2025',
        badges: const [],
        contactMode: entry.key,
      );
      final b = MockProfilePublicBloc();
      final loadedState = ProfilePublicLoaded(
        profile: profile,
        recentRatings: _ratingSummary,
      );
      when(() => b.state).thenReturn(loadedState);
      when(() => b.stream).thenAnswer((_) => Stream.value(loadedState));

      await tester.pumpWidget(_wrap(b));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text(entry.value, skipOffstage: false), findsOneWidget);
    }
  });

  // ── 12. Ligne méta (rating/avis/memberSince) ──────────────────────────────

  testWidgets('ligne méta : singulier "1 avis" en français', (tester) async {
    await tester.pumpWidget(_wrapLoaded(profile: _profileOneReview));
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      find.textContaining('4,5 · 1 avis · mars 2025', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('ligne méta : "12 avis" en français (pas de forme spéciale)', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapLoaded(profile: _profileTwelveReviews));
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      find.textContaining('4,5 · 12 avis · mars 2025', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets(
    'anglais : ligne méta, pastilles PRO/vérifié et statistiques traduites',
    (tester) async {
      useEnglish();
      const profile = ProfilePublicModel(
        userId: _userId,
        displayName: 'Fatou Diallo',
        kycVerified: true,
        isProAccount: true,
        gpPro: false,
        completedBidsCount: 3,
        averageRating: 4.5,
        ratingCount: 1,
        memberSince: 'mars 2025',
        badges: [],
      );

      await tester.pumpWidget(_wrapLoaded(profile: profile));
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.textContaining('4.5 · 1 review · mars 2025', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('✓ Verified', skipOffstage: false), findsOneWidget);
      expect(find.text('Pro', skipOffstage: false), findsOneWidget);
      expect(find.text('Rating', skipOffstage: false), findsOneWidget);
      expect(find.text('Deliveries', skipOffstage: false), findsOneWidget);
    },
  );

  testWidgets('anglais : douze avis traduits en "12 reviews"', (tester) async {
    useEnglish();

    await tester.pumpWidget(_wrapLoaded(profile: _profileTwelveReviews));
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      find.textContaining('4.5 · 12 reviews · mars 2025', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets(
    'ligne méta : trop longue pour une ligne, elle passe sur deux au lieu d\'être coupée (FLUTTER-S2)',
    (tester) async {
      // Police de test à chasse fixe (12 px par caractère) : la ligne de ce profil
      // (« ⭐ 4,5 · 12 avis · mars 2025 ») ne tient pas dans les ~200 px du bandeau.
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_wrapLoaded(profile: _profileTwelveReviews));
      await tester.pump(const Duration(milliseconds: 600));

      final finder = find.byKey(const Key('profile-public-meta-line'));
      expect(tester.widget<Text>(finder).maxLines, 2);
      expect(
        tester.renderObject<RenderParagraph>(finder).didExceedMaxLines,
        isFalse,
        reason: 'rien n\'est remplacé par « … »',
      );
      // Deux lignes de texte : plus haut qu'une seule.
      expect(tester.getSize(finder).height, greaterThanOrEqualTo(30));
      // Le texte entier reste dans l'arbre, ancienneté comprise.
      expect(
        find.textContaining('mars 2025', skipOffstage: false),
        findsOneWidget,
      );
    },
  );

  testWidgets('la note ouvre la feuille des avis (FLUTTER-RY)', (tester) async {
    final reviewsCubit = MockUserReviewsCubit();
    final state = UserReviewsLoaded(
      summary: _ratingSummary,
      allRatings: _ratingSummary.ratings,
    );
    when(() => reviewsCubit.state).thenReturn(state);
    when(
      () => reviewsCubit.stream,
    ).thenAnswer((_) => Stream<UserReviewsState>.value(state));
    when(() => reviewsCubit.close()).thenAnswer((_) async {});
    when(
      () => reviewsCubit.load(any(), seed: any(named: 'seed')),
    ).thenAnswer((_) async {});
    when(() => reviewsCubit.loadNextPage(any())).thenAnswer((_) async {});
    if (getIt.isRegistered<UserReviewsCubit>()) {
      getIt.unregister<UserReviewsCubit>();
    }
    getIt.registerFactory<UserReviewsCubit>(() => reviewsCubit);
    addTearDown(() {
      if (getIt.isRegistered<UserReviewsCubit>()) {
        getIt.unregister<UserReviewsCubit>();
      }
    });

    await tester.pumpWidget(_wrapLoaded(profile: _profileOneReview));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Avis'), findsNothing);

    await tester.tap(find.byKey(const Key('profile-public-rating-tap')));
    await tester.pumpAndSettle();

    expect(find.text('Avis'), findsOneWidget);
    verify(
      () => reviewsCubit.load(_userId, seed: any(named: 'seed')),
    ).called(1);
  });

  testWidgets('la zone de la note fait au moins 44 pt de haut', (tester) async {
    await tester.pumpWidget(_wrapLoaded(profile: _profileOneReview));
    await tester.pump(const Duration(milliseconds: 600));

    expect(
      tester.getSize(find.byKey(const Key('profile-public-rating-tap'))).height,
      greaterThanOrEqualTo(44),
    );
  });

  testWidgets('sans avis, la ligne n\'est pas touchable', (tester) async {
    const profile = ProfilePublicModel(
      userId: _userId,
      displayName: 'Fatou Diallo',
      kycVerified: false,
      isProAccount: false,
      gpPro: false,
      completedBidsCount: 0,
      averageRating: 0,
      ratingCount: 0,
      memberSince: 'mars 2025',
      badges: [],
    );

    await tester.pumpWidget(_wrapLoaded(profile: profile));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byKey(const Key('profile-public-rating-tap')), findsNothing);
    expect(find.byKey(const Key('profile-public-meta-line')), findsOneWidget);
  });

  // ── 13. Non-régression date d'avis (remplacement dd/MM/yyyy -> yMd) ──────

  testWidgets(
    'date d\'avis au format français (non-régression, DateTime(2026, 10, 6, 14, 5))',
    (tester) async {
      final summaryWithFixedDate = RatingSummary(
        averageRating: 4.5,
        ratingCount: 1,
        distribution: const {1: 0, 2: 0, 3: 0, 4: 0, 5: 1},
        ratings: [
          RatingItem(
            stars: 5,
            createdAt: DateTime(2026, 10, 6, 14, 5),
            excluded: false,
            authorName: 'Fixed Date',
          ),
        ],
        page: 0,
        totalPages: 1,
      );
      final b = MockProfilePublicBloc();
      final loadedState = ProfilePublicLoaded(
        profile: _profile,
        recentRatings: summaryWithFixedDate,
      );
      when(() => b.state).thenReturn(loadedState);
      when(() => b.stream).thenAnswer((_) => Stream.value(loadedState));

      await tester.pumpWidget(_wrap(b));
      await tester.pump(const Duration(milliseconds: 600));

      // Ancien motif 'dd/MM/yyyy' : rendu identique après passage à
      // DateFormat.yMd(locale).
      expect(find.text('06/10/2026', skipOffstage: false), findsOneWidget);
    },
  );

  testWidgets('date d\'avis au format anglais (DateTime(2026, 10, 6, 14, 5))', (
    tester,
  ) async {
    useEnglish();
    final summaryWithFixedDate = RatingSummary(
      averageRating: 4.5,
      ratingCount: 1,
      distribution: const {1: 0, 2: 0, 3: 0, 4: 0, 5: 1},
      ratings: [
        RatingItem(
          stars: 5,
          createdAt: DateTime(2026, 10, 6, 14, 5),
          excluded: false,
          authorName: 'Fixed Date',
        ),
      ],
      page: 0,
      totalPages: 1,
    );
    final b = MockProfilePublicBloc();
    final loadedState = ProfilePublicLoaded(
      profile: _profile,
      recentRatings: summaryWithFixedDate,
    );
    when(() => b.state).thenReturn(loadedState);
    when(() => b.stream).thenAnswer((_) => Stream.value(loadedState));

    await tester.pumpWidget(_wrap(b));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('10/6/2026', skipOffstage: false), findsOneWidget);
  });

  // ── Bandeau bleu et coche selon le niveau du compte ───────────────────────

  ProfilePublicModel tier({
    bool kyc = true,
    bool pro = false,
    bool gp = false,
  }) => ProfilePublicModel(
    userId: _userId,
    displayName: 'Awa Diallo',
    kycVerified: kyc,
    isProAccount: pro,
    gpPro: gp,
    completedBidsCount: 47,
    averageRating: 4.9,
    ratingCount: 32,
    memberSince: 'mars 2025',
    badges: const [],
  );

  Future<DonyVerifiedBadge?> pumpBadge(
    WidgetTester tester,
    ProfilePublicModel profile,
  ) async {
    await tester.pumpWidget(_wrapLoaded(profile: profile));
    await tester.pump(const Duration(milliseconds: 600));
    final finder = find.byKey(const Key('profile-public-verified-badge'));
    return finder.evaluate().isEmpty
        ? null
        : tester.widget<DonyVerifiedBadge>(finder);
  }

  testWidgets('header : même fond que les autres écrans, sans dégradé', (
    tester,
  ) async {
    await pumpBadge(tester, tier());
    final header = tester.widget<Container>(
      find.byKey(const Key('profile-public-header')),
    );
    final surface = Theme.of(
      tester.element(find.byKey(const Key('profile-public-header'))),
    ).colorScheme.surface;
    expect(header.color, surface);
    expect(header.decoration, isNull);
  });

  testWidgets('coche bleue : vérifié seul', (tester) async {
    final badge = await pumpBadge(tester, tier());
    expect(badge, isNotNull);
    expect(badge!.pro, isFalse);
    expect(badge.gpPro, isFalse);
    expect(
      DonyVerifiedBadge.colorFor(pro: badge.pro, gpPro: badge.gpPro),
      DonyColors.primary,
    );
  });

  testWidgets('coche argent : GP Pro vérifié', (tester) async {
    final badge = await pumpBadge(tester, tier(gp: true));
    expect(badge!.gpPro, isTrue);
    expect(
      DonyVerifiedBadge.colorFor(pro: badge.pro, gpPro: badge.gpPro),
      DonyColors.kycBadgeGpPro,
    );
  });

  testWidgets('coche or : PRO vérifié', (tester) async {
    final badge = await pumpBadge(tester, tier(pro: true));
    expect(badge!.pro, isTrue);
    expect(
      DonyVerifiedBadge.colorFor(pro: badge.pro, gpPro: badge.gpPro),
      DonyColors.kycBadgeGold,
    );
  });

  testWidgets('coche or : PRO et GP Pro, le PRO prime', (tester) async {
    final badge = await pumpBadge(tester, tier(pro: true, gp: true));
    expect(badge!.pro, isTrue);
    expect(badge.gpPro, isTrue);
    expect(
      DonyVerifiedBadge.colorFor(pro: badge.pro, gpPro: badge.gpPro),
      DonyColors.kycBadgeGold,
    );
  });

  Color? pillColor(WidgetTester tester, String label) {
    final box = tester.widget<Container>(
      find
          .ancestor(of: find.text(label), matching: find.byType(Container))
          .first,
    );
    return (box.decoration! as BoxDecoration).color;
  }

  testWidgets('pastilles pleines : Vérifié bleu, PRO or, GP Pro vert', (
    tester,
  ) async {
    await pumpBadge(tester, tier(pro: true, gp: true));
    final primary = Theme.of(
      tester.element(find.byKey(const Key('profile-public-header'))),
    ).colorScheme.primary;
    expect(pillColor(tester, '✓ Vérifié'), primary);
    expect(pillColor(tester, 'PRO'), DonyColors.kycBadgeGold);
    expect(pillColor(tester, 'GP Pro'), DonyColors.kycBadgeGpPro);
  });

  testWidgets('pas de coche quand l\'identité n\'est pas vérifiée', (
    tester,
  ) async {
    expect(await pumpBadge(tester, tier(kyc: false, gp: true)), isNull);
  });

  // ── En cours : trajets et demandes ouverts du membre ───────────────────────

  testWidgets('profil d\'un autre + cubit fourni → section « En cours »', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrapLoaded(profile: _profile, listings: _listingsCubit()),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('En cours'), findsOneWidget);
    expect(find.byType(DonyDetailSkeleton), findsNothing);
  });

  testWidgets('mon profil → pas de section « En cours »', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _wrapLoaded(
        profile: _profile,
        listings: _listingsCubit(),
        authUserId: _userId, // same → own profile
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('En cours'), findsNothing);
  });

  testWidgets('sans cubit fourni (anciens appelants) → profil inchangé', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapLoaded(profile: _profile));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('En cours'), findsNothing);
    expect(find.text('Fatou Diallo'), findsWidgets);
  });

  // ── Statut du voyageur : GP Pro ou particulier (lot 2b) ──────────────────

  ProfilePublicModel statusProfile({
    TravelerStatus? status,
    bool gpPro = true,
    String? name,
    String? number,
    String? country,
  }) => ProfilePublicModel(
    userId: _userId,
    displayName: 'Diallo Express',
    kycVerified: true,
    isProAccount: false,
    gpPro: gpPro,
    completedBidsCount: 12,
    averageRating: 4.8,
    ratingCount: 7,
    memberSince: 'mars 2025',
    badges: const [],
    travelerStatus: status,
    businessName: name,
    businessRegistrationNumber: number,
    businessCountry: country,
  );

  const explainer =
      'Un GP Pro est un voyageur professionnel : il transporte des colis dans '
      "le cadre d'une activité déclarée. Son profil a été examiné par l'équipe "
      "Yadony. Ce badge n'est pas une garantie de Yadony sur le transport.";

  group('statut du voyageur sur le profil public', () {
    testWidgets('GP Pro avec entreprise : une ligne, la mention et '
        "l'accordéon replié", (tester) async {
      await tester.pumpWidget(
        _wrapLoaded(
          profile: statusProfile(
            status: TravelerStatus.professional,
            name: 'Diallo Express SARL',
            number: 'CI-ABJ-2021-B-12345',
            country: 'CI',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(GpProBadge, skipOffstage: false), findsOneWidget);
      expect(
        find.text(
          'Diallo Express SARL · Immatriculation n° CI-ABJ-2021-B-12345 · '
          "Côte d'Ivoire",
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(
        find.text('Entreprise déclarée par le voyageur', skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text("Qu'est-ce qu'un GP Pro ?", skipOffstage: false),
        findsOneWidget,
      );
      // Replié par défaut : le texte de l'explication n'est pas à l'écran.
      expect(find.text(explainer), findsNothing);
      // L'ancien tableau Statut / Raison sociale / Immatriculation / Pays
      // n'existe plus.
      expect(find.text('Statut', skipOffstage: false), findsNothing);
      expect(find.text('Raison sociale', skipOffstage: false), findsNothing);
      expect(find.text('Professionnel', skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets("l'accordéon s'ouvre au toucher et montre la phrase", (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapLoaded(
          profile: statusProfile(
            status: TravelerStatus.professional,
            name: 'Diallo Express SARL',
            number: 'CI-ABJ-2021-B-12345',
            country: 'CI',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      final title = find.text("Qu'est-ce qu'un GP Pro ?", skipOffstage: false);
      await tester.ensureVisible(title);
      await tester.pumpAndSettle();
      await tester.tap(title);
      await tester.pumpAndSettle();

      expect(find.text(explainer), findsOneWidget);
    });

    testWidgets('GP Pro sans entreprise (badge ancien) : accordéon seul, '
        'pas de ligne entreprise', (tester) async {
      await tester.pumpWidget(_wrapLoaded(profile: statusProfile()));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(GpProBadge, skipOffstage: false), findsOneWidget);
      expect(
        find.text("Qu'est-ce qu'un GP Pro ?", skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text('Entreprise déclarée par le voyageur', skipOffstage: false),
        findsNothing,
      );
      expect(find.textContaining('Immatriculation'), findsNothing);
    });

    testWidgets('GP Pro avec le seul nom : pas de segment vide', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapLoaded(
          profile: statusProfile(
            status: TravelerStatus.professional,
            name: 'Diallo Express SARL',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.text('Diallo Express SARL', skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text('Entreprise déclarée par le voyageur', skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('particulier : la pastille « Particulier », rien d’autre', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapLoaded(
          profile: statusProfile(
            status: TravelerStatus.individual,
            gpPro: false,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Particulier', skipOffstage: false), findsOneWidget);
      expect(find.byType(GpProBadge, skipOffstage: false), findsNothing);
      expect(
        find.text("Qu'est-ce qu'un GP Pro ?", skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('statut absent (ancien back) et pas GP Pro : aucune pastille '
        'de statut', (tester) async {
      await tester.pumpWidget(
        _wrapLoaded(profile: statusProfile(gpPro: false)),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Particulier', skipOffstage: false), findsNothing);
      expect(find.byType(GpProBadge, skipOffstage: false), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('360 dp, anglais, entreprise à longs libellés : aucune '
        'exception', (tester) async {
      useEnglish();
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _wrapLoaded(
          profile: statusProfile(
            status: TravelerStatus.professional,
            name: 'Diallo Express Transport International SARL',
            number: 'CI-ABJ-2021-B-1234567890-LONG',
            country: 'CI',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(tester.takeException(), isNull);
      expect(
        find.text('Company declared by the traveler', skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.text('What is a GP Pro?', skipOffstage: false),
        findsOneWidget,
      );
    });
  });
}
