import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/pro_flag.dart';
import 'package:dony/core/design/widgets/dony_avatar.dart';
import 'package:dony/core/design/widgets/dony_feedback_button.dart';
import 'package:dony/core/design/widgets/dony_skeleton.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/models/connect_account_status.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/billing/bloc/subscription_bloc.dart';
import 'package:dony/features/billing/data/billing_repository.dart';
import 'package:dony/features/billing/data/models/pro_subscription_model.dart';
import 'package:dony/features/gp_pro/bloc/gp_pro_status_signal.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/bid_bloc.dart';
import 'package:dony/features/matching/bloc/bid_event.dart';
import 'package:dony/features/matching/bloc/bid_state.dart';
import 'package:dony/features/payments/wallet/bloc/wallet_bloc.dart';
import 'package:dony/features/payments/wallet/data/models/wallet_model.dart';
import 'package:dony/features/profile/presentation/profile_screen.dart';
import 'package:dony/features/profile/presentation/widgets/pending_deletion_banner.dart';
import 'package:dony/features/profile/presentation/widgets/profile_sections.dart';
import 'package:dony/features/profile/presentation/widgets/profile_skeleton.dart';
import 'package:dony/features/profile/presentation/widgets/wallet_balance_card.dart';
import 'package:dony/features/referral/bloc/referral_bloc.dart';
import 'package:dony/features/rewards/bloc/wheels_cubit.dart';
import 'package:dony/features/settings/bloc/account_deletion_bloc.dart';
import 'package:dony/features/settings/bloc/business_prefs_bloc.dart';
import 'package:dony/features/settings/data/account_deletion_repository.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/currency_test_doubles.dart';
import '../../../helpers/l10n_test_helpers.dart';
import '../../rewards/rewards_test_doubles.dart';

// ── Mocks ─────────────────────────────────────────────────────────────────────

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class MockAccountDeletionBloc
    extends MockBloc<AccountDeletionEvent, AccountDeletionState>
    implements AccountDeletionBloc {}

class MockBidBloc extends MockBloc<BidEvent, BidState> implements BidBloc {}

class MockAnnouncementBloc
    extends MockBloc<AnnouncementEvent, AnnouncementState>
    implements AnnouncementBloc {}

class MockReferralBloc extends MockBloc<ReferralEvent, ReferralState>
    implements ReferralBloc {}

class MockWalletBloc extends MockBloc<WalletEvent, WalletState>
    implements WalletBloc {}

/// Fourni à l'échelle de l'application dans `app.dart` : la section ARGENT le
/// lit pour savoir si Stripe couvre le pays avant de proposer l'activation
/// carte.
class MockStripeAccountBloc
    extends MockBloc<StripeAccountEvent, StripeAccountState>
    implements StripeAccountBloc {}

/// L'écran monte désormais `SubscriptionBannerHost` (isProAccount: true)
/// pour un compte PRO, qui se fournit lui-même son `SubscriptionBloc` via
/// GetIt : ce dépôt doit exister dans la registry de test, sinon le montage
/// jette une exception qui casse le scroll de toute la page.
class MockBillingRepository extends Mock implements BillingRepository {}

// ── Fallback values ───────────────────────────────────────────────────────────

class FakeAuthEvent extends Fake implements AuthEvent {}

class FakeAccountDeletionEvent extends Fake implements RequestDeletion {}

class FakeBidEvent extends Fake implements BidEvent {}

class FakeAnnouncementEvent extends Fake implements AnnouncementEvent {}

class FakeReferralEvent extends Fake implements ReferralEvent {}

// ── Fixtures ──────────────────────────────────────────────────────────────────

/// Modèle double rôle : depuis l'inscription unifiée, tout compte porte les
/// deux rôles. C'est l'utilisateur de référence des tests.
const _dualRoleUser = UserModel(
  id: 'user-4',
  firstName: 'Dual',
  lastName: 'Role',
  roles: ['TRAVELER', 'SENDER'],
  kycStatus: 'NOT_STARTED',
  status: 'ACTIVE',
);

/// Compte encore mono-rôle (données antérieures au modèle double rôle) : la
/// page doit lui proposer exactement les mêmes sections.
const _senderOnlyUser = UserModel(
  id: 'user-1',
  firstName: 'Alice',
  lastName: 'Dupont',
  roles: ['SENDER'],
  kycStatus: 'NOT_STARTED',
  status: 'ACTIVE',
);

const _verifiedUser = UserModel(
  id: 'user-3',
  firstName: 'Amadou',
  lastName: 'Diallo',
  roles: ['TRAVELER', 'SENDER'],
  kycStatus: 'VERIFIED',
  status: 'ACTIVE',
  totalTrips: 3,
);

final _pendingDeletionUser = UserModel(
  id: 'user-2',
  firstName: 'Bob',
  lastName: 'Martin',
  roles: const ['SENDER', 'TRAVELER'],
  kycStatus: 'NOT_STARTED',
  status: 'PENDING_DELETION',
  deletionRequestedAt: DateTime(2026, 5),
);

// ── Test harness ──────────────────────────────────────────────────────────────

Widget _buildTestHarness({
  required MockAuthBloc authBloc,
  required MockAccountDeletionBloc deletionBloc,
  required MockBidBloc bidBloc,
  required MockAnnouncementBloc announcementBloc,
  required MockReferralBloc referralBloc,
  required MockWalletBloc walletBloc,
  required MockStripeAccountBloc stripeAccountBloc,
  required MockBusinessPrefsBloc businessPrefsBloc,
  WheelsCubit? wheels,
}) {
  Widget stub(String label) => Scaffold(body: Text(label));

  final routes = <RouteBase>[
    GoRoute(
      path: '/',
      builder: (_, _) => MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<AccountDeletionBloc>.value(value: deletionBloc),
          BlocProvider<BidBloc>.value(value: bidBloc),
          BlocProvider<AnnouncementBloc>.value(value: announcementBloc),
          BlocProvider<ReferralBloc>.value(value: referralBloc),
          BlocProvider<WalletBloc>.value(value: walletBloc),
          BlocProvider<StripeAccountBloc>.value(value: stripeAccountBloc),
          BlocProvider<BusinessPrefsBloc>.value(value: businessPrefsBloc),
          if (wheels != null) BlocProvider<WheelsCubit>.value(value: wheels),
        ],
        child: const ProfileScreen(),
      ),
    ),
    GoRoute(path: '/auth/method', builder: (_, _) => stub('AuthMethod')),
    GoRoute(path: '/settings', builder: (_, _) => stub('Settings')),
    GoRoute(path: '/settings/data', builder: (_, _) => stub('DataSettings')),
    GoRoute(
      path: '/settings/preferences',
      builder: (_, _) => stub('PreferencesScreen'),
    ),
    GoRoute(path: '/profile/public', builder: (_, _) => stub('PublicProfile')),
    GoRoute(path: '/profile/reviews', builder: (_, _) => stub('Reviews')),
    GoRoute(path: '/disputes', builder: (_, _) => stub('Disputes')),
    GoRoute(path: '/profile/help/faq', builder: (_, _) => stub('FAQ')),
    GoRoute(path: '/profile/community', builder: (_, _) => stub('Community')),
    GoRoute(path: '/support', builder: (_, _) => stub('Contact')),
    GoRoute(
      path: '/payments/onboarding',
      builder: (_, _) => stub('PaymentsOnboarding'),
    ),
    GoRoute(
      path: '/payments/commission-method',
      builder: (_, _) => stub('CommissionMethod'),
    ),
    GoRoute(
      path: '/payments/mobile-money/account',
      builder: (_, _) => stub('MobileMoneyAccount'),
    ),
    GoRoute(path: '/payments/wallet', builder: (_, _) => stub('Wallet')),
    GoRoute(
      path: '/payments/wallet/topup/method',
      builder: (_, _) => stub('TopupMethod'),
    ),
    GoRoute(path: '/profile/referral', builder: (_, _) => stub('Referral')),
    GoRoute(
      path: '/profile/upgrade-to-pro',
      builder: (_, _) => stub('UpgradeToPro'),
    ),
    GoRoute(
      path: '/profile/subscriptions',
      builder: (_, _) => stub('Subscriptions'),
    ),
    GoRoute(
      path: '/recipient-invitations',
      builder: (_, _) => stub('RecipientInvitations'),
    ),
    GoRoute(path: '/profile/edit', builder: (_, _) => stub('EditProfile')),
    GoRoute(path: '/profile/gp-pro', builder: (_, _) => stub('GpPro')),
  ];

  return MaterialApp.router(
    routerConfig: GoRouter(initialLocation: '/', routes: routes),
    // Simule la safe-area (barre de statut) présente sur tout device réel.
    // Sans elle, MediaQuery.padding.top vaut 0 en widget test et le header
    // collapsible perd ~44px de marge, ce qui le fait déborder.
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(padding: const EdgeInsets.only(top: 44)),
      child: child!,
    ),
  );
}

/// La page est un scroll unique : la plupart des lignes sont hors écran au
/// premier rendu. `scrollUntilVisible` sur le seul Scrollable de la page.
Future<void> _scrollTo(
  WidgetTester tester,
  Finder target, {
  bool settle = true,
}) async {
  await tester.scrollUntilVisible(
    target,
    240,
    // Le header replié contient un SingleChildScrollView (non scrollable) :
    // on vise explicitement celui de la page.
    scrollable: find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .last,
  );
  // `settle: false` pour les écrans portant une animation infinie (le spinner
  // du KYC en cours) : pumpAndSettle ne rendrait jamais la main.
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(seconds: 1));
  }
}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockAccountDeletionRepository extends Mock
    implements AccountDeletionRepository {}

void main() {
  late _MockAnalyticsService analyticsService;
  setUpAll(() {
    registerFallbackValue(FakeAuthEvent());
    registerFallbackValue(const ReactivateAccount());
    registerFallbackValue(FakeBidEvent());
    registerFallbackValue(FakeAnnouncementEvent());
    registerFallbackValue(FakeReferralEvent());
    registerFallbackValue(WalletLoadRequested());
  });

  late MockAuthBloc authBloc;
  late MockAccountDeletionBloc deletionBloc;
  late MockBusinessPrefsBloc businessPrefsBloc;
  late MockBidBloc bidBloc;
  late MockAnnouncementBloc announcementBloc;
  late MockReferralBloc referralBloc;
  late MockWalletBloc walletBloc;
  late MockStripeAccountBloc stripeAccountBloc;

  setUp(() {
    // Offre PRO ouverte par défaut : la tuile « Passer en compte PRO » et le
    // bandeau d'abonnement en dépendent. Le cas « offre fermée » a son test.
    setProEnabled(true);
    addTearDown(() => setProEnabled(kProEnabledDefault));

    authBloc = MockAuthBloc();
    deletionBloc = MockAccountDeletionBloc();
    businessPrefsBloc = stubBusinessPrefsBloc();
    // AccountSetupCard lit le consentement analytics via getIt : un service
    // non configure compte comme « repondu », l'etape consentement est donc
    // consideree faite — les fixtures de cette page testent le reste.
    final analytics = _MockAnalyticsService();
    when(() => analytics.isConfigured).thenReturn(false);
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    if (getIt.isRegistered<AnalyticsService>()) {
      getIt.unregister<AnalyticsService>();
    }
    getIt.registerSingleton<AnalyticsService>(analytics);
    addTearDown(() => getIt.unregister<AnalyticsService>());
    analyticsService = analytics;

    // La feuille de suppression ouvre son propre cubit d'éligibilité, qui
    // interroge le serveur via getIt. Un dépôt qui échoue suffit : le cubit
    // est fail-open, la feuille s'affiche quand même.
    final deletionRepo = _MockAccountDeletionRepository();
    when(
      () => deletionRepo.checkEligibility(),
    ).thenThrow(Exception('hors ligne'));
    if (getIt.isRegistered<AccountDeletionRepository>()) {
      getIt.unregister<AccountDeletionRepository>();
    }
    getIt.registerSingleton<AccountDeletionRepository>(deletionRepo);
    addTearDown(() => getIt.unregister<AccountDeletionRepository>());

    // Inerte par défaut (abonnement actif, sans résiliation programmée) :
    // aucune de ces fixtures ne teste le bandeau lui-même (voir
    // subscription_banner_host_test.dart), seulement que sa présence ne
    // casse pas le reste de l'écran pour un compte PRO.
    final billingRepo = MockBillingRepository();
    when(() => billingRepo.getSubscription()).thenAnswer(
      (_) async => const ProSubscriptionModel(
        active: true,
        status: ProSubscriptionStatus.active,
        source: ProSubscriptionSource.stripe,
        billingCycle: 'monthly',
        currentPeriodEnd: null,
        cancelAtPeriodEnd: false,
        graceExpiresAt: null,
      ),
    );
    if (getIt.isRegistered<BillingRepository>()) {
      getIt.unregister<BillingRepository>();
    }
    getIt.registerLazySingleton<BillingRepository>(() => billingRepo);
    addTearDown(() {
      if (getIt.isRegistered<BillingRepository>()) {
        getIt.unregister<BillingRepository>();
      }
    });
    if (getIt.isRegistered<SubscriptionBloc>()) {
      getIt.unregister<SubscriptionBloc>();
    }
    getIt.registerFactory<SubscriptionBloc>(
      () => SubscriptionBloc(
        getIt<BillingRepository>(),
        getIt<AnalyticsService>(),
      ),
    );
    addTearDown(() {
      if (getIt.isRegistered<SubscriptionBloc>()) {
        getIt.unregister<SubscriptionBloc>();
      }
    });

    bidBloc = MockBidBloc();
    announcementBloc = MockAnnouncementBloc();
    referralBloc = MockReferralBloc();
    walletBloc = MockWalletBloc();
    stripeAccountBloc = MockStripeAccountBloc();

    // Pays couvert par Stripe : comportement de reference des tests de cette
    // page, le CTA d'activation carte reste donc propose.
    whenListen<StripeAccountState>(
      stripeAccountBloc,
      const Stream.empty(),
      initialState: const StripeAccountReady(
        ConnectAccountStatus(status: 'NOT_CREATED'),
      ),
    );

    whenListen<BidState>(
      bidBloc,
      const Stream.empty(),
      initialState: BidInitial(),
    );
    whenListen<AnnouncementState>(
      announcementBloc,
      const Stream.empty(),
      initialState: AnnouncementInitial(),
    );
    whenListen<ReferralState>(
      referralBloc,
      const Stream.empty(),
      initialState: const ReferralInitial(),
    );
    whenListen<WalletState>(
      walletBloc,
      const Stream.empty(),
      initialState: WalletLoaded(
        const WalletModel(balance: 45, currency: 'EUR', transactions: []),
      ),
    );
  });

  Future<void> pumpWith(
    WidgetTester tester,
    UserModel user, {
    bool settle = true,
    WheelsCubit? wheels,
  }) async {
    whenListen<AuthState>(
      authBloc,
      const Stream.empty(),
      initialState: AuthAuthenticated(user),
    );
    whenListen<AccountDeletionState>(
      deletionBloc,
      const Stream.empty(),
      initialState: const AccountDeletionInitial(),
    );

    await tester.pumpWidget(
      _buildTestHarness(
        authBloc: authBloc,
        deletionBloc: deletionBloc,
        bidBloc: bidBloc,
        announcementBloc: announcementBloc,
        referralBloc: referralBloc,
        walletBloc: walletBloc,
        stripeAccountBloc: stripeAccountBloc,
        businessPrefsBloc: businessPrefsBloc,
        wheels: wheels,
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump(const Duration(seconds: 1));
      // flutter_animate programme un Timer de durée zéro à chaque initState
      // d'entrée. Sans ces passes finales, ceux des widgets construits au
      // dernier build restent en attente et le test échoue au dispose, pour
      // une raison qui n'a rien à voir avec ce qu'il vérifie.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
    }
  }

  // ── Page unique ─────────────────────────────────────────────────────────────

  group('Page unique — plus d\'onglets', () {
    testWidgets('aucune TabBar ni TabBarView', (tester) async {
      await pumpWith(tester, _dualRoleUser);

      expect(find.byType(TabBar), findsNothing);
      expect(find.byType(TabBarView), findsNothing);
      expect(find.text('Activité'), findsNothing);
      expect(find.text('Compte'), findsNothing);
      expect(find.text('Réglages'), findsNothing);
    });

    testWidgets('un seul Scrollable porte toute la page', (tester) async {
      await pumpWith(tester, _dualRoleUser);

      // Le header (sonde de mesure) n'est pas scrollable : seule la page l'est.
      expect(find.byType(CustomScrollView), findsOneWidget);
    });

    testWidgets('les six libellés de section sont sur la même page', (
      tester,
    ) async {
      await pumpWith(tester, _dualRoleUser);

      for (final label in [
        'Mon compte',
        'Argent',
        'Ma réputation',
        'Mes avantages',
        'Suivi',
        'Aide',
      ]) {
        // Titre de section (un libellé de ligne peut porter le même texte).
        final section = find.descendant(
          of: find.byType(ProfileSectionLabel),
          matching: find.text(label),
        );
        await _scrollTo(tester, section);
        expect(section, findsOneWidget, reason: 'section $label');
      }
    });

    testWidgets('la section GP Pro est entre Argent et Ma réputation', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpWith(tester, _dualRoleUser);

      final money = tester.getTopLeft(find.text('Argent')).dy;
      final gpPro = tester.getTopLeft(find.text('GP Pro')).dy;
      final reputation = tester.getTopLeft(find.text('Ma réputation')).dy;
      expect(money, lessThan(gpPro));
      expect(gpPro, lessThan(reputation));
      // Sans cubit GP Pro dans le graphe (tests), la ligne se dégrade.
      expect(find.text('Devenir GP Pro'), findsOneWidget);
    });

    testWidgets('les entrées toujours migrées vers Activités ont disparu', (
      tester,
    ) async {
      await pumpWith(tester, _dualRoleUser);
      await _scrollTo(tester, find.text('Aide'));

      expect(find.text('Mes négociations'), findsNothing);
      expect(find.text('Mes colis'), findsNothing);
      expect(find.text('Mes trajets et colis'), findsNothing);
    });

    testWidgets('la section ARGENT est traduite en anglais', (tester) async {
      useEnglish();
      await pumpWith(tester, _dualRoleUser);

      await _scrollTo(tester, find.text('Money'));
      expect(find.text('Money'), findsOneWidget);
      expect(find.text('Argent'), findsNothing);
    });
  });

  // ── Modèle double rôle ──────────────────────────────────────────────────────

  group('Modèle double rôle — aucune section conditionnée au rôle', () {
    for (final entry in {
      'double rôle': _dualRoleUser,
      'compte encore mono-rôle': _senderOnlyUser,
    }.entries) {
      testWidgets('${entry.key} : section ARGENT complète', (tester) async {
        await pumpWith(tester, entry.value);

        await _scrollTo(tester, find.byType(WalletBalanceCard));
        expect(find.byType(WalletBalanceCard), findsOneWidget, reason: 'Solde');

        for (final label in [
          'Recevoir mes paiements',
          'Versement mobile money',
          'Carte des frais de service en espèces',
          'Préférences',
        ]) {
          await _scrollTo(tester, find.text(label));
          expect(find.text(label), findsOneWidget, reason: label);
        }
      });

      testWidgets(
        '${entry.key} : pays non couvert — plus d\'entrée « Recevoir mes '
        'paiements »',
        (tester) async {
          // Cette entrée mène au même onboarding Connect que le CTA carte.
          // La masquer d'un côté sans l'autre laissait la porte ouverte
          // douze lignes plus bas, dans la même section.
          whenListen<StripeAccountState>(
            stripeAccountBloc,
            const Stream.empty(),
            initialState: const StripeAccountReady(
              ConnectAccountStatus(
                status: 'NOT_CREATED',
                connectAvailableInCountry: false,
              ),
            ),
          );

          await pumpWith(tester, entry.value);

          expect(find.text('Recevoir mes paiements'), findsNothing);
          // Le reste de la section ARGENT n'est pas concerné.
          await _scrollTo(
            tester,
            find.text('Carte des frais de service en espèces'),
          );
          expect(
            find.text('Carte des frais de service en espèces'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        '${entry.key} : « Ma grille de prix » ne figure plus dans le profil',
        (tester) async {
          // L'entrée vit désormais dans les outils de l'onglet Activités.
          // Deux portes vers le même écran, c'est deux endroits à tenir à
          // jour et un utilisateur qui se demande si elles diffèrent.
          await pumpWith(tester, entry.value);

          // ProfileListSection est un Column : dès que « Carte commission
          // espèces » est à l'écran, toutes les tuiles de la section ARGENT
          // sont construites. L'absence se lit donc ici, sans balayer la page.
          await _scrollTo(
            tester,
            find.text('Carte des frais de service en espèces'),
          );

          expect(find.text('Mes prix par article'), findsNothing);
        },
      );

      testWidgets('${entry.key} : peut passer en compte PRO', (tester) async {
        await pumpWith(tester, entry.value);
        await _scrollTo(tester, find.text('Passer en compte PRO'));

        expect(find.text('Passer en compte PRO'), findsOneWidget);
      });
    }

    testWidgets('compte déjà PRO : la ligne devient « Mon profil PRO »', (
      tester,
    ) async {
      await pumpWith(
        tester,
        const UserModel(
          id: 'pro-1',
          firstName: 'Pro',
          lastName: 'User',
          roles: ['TRAVELER', 'SENDER'],
          kycStatus: 'VERIFIED',
          status: 'ACTIVE',
          isProAccount: true,
        ),
      );
      await _scrollTo(tester, find.text('Mon profil PRO'));

      expect(find.text('Mon profil PRO'), findsOneWidget);
      expect(find.text('Passer en compte PRO'), findsNothing);
    });

    testWidgets(
      'offre PRO fermée (pro_enabled=false) : aucune tuile PRO, le reste de '
      '« Mes avantages » demeure',
      (tester) async {
        setProEnabled(false);
        await pumpWith(tester, _dualRoleUser);
        // On se place sur la section, sinon une tuile hors écran ne serait
        // simplement pas construite et « findsNothing » ne prouverait rien.
        await _scrollTo(tester, find.text('Parrainages'));

        expect(find.text('Parrainages'), findsOneWidget);
        expect(find.text('Passer en compte PRO'), findsNothing);
        expect(find.text('Mon profil PRO'), findsNothing);
      },
    );

    testWidgets(
      'offre PRO fermée : un compte déjà PRO ne voit pas « Mon profil PRO » '
      'non plus',
      (tester) async {
        setProEnabled(false);
        await pumpWith(
          tester,
          const UserModel(
            id: 'pro-2',
            firstName: 'Pro',
            lastName: 'User',
            roles: ['TRAVELER', 'SENDER'],
            kycStatus: 'VERIFIED',
            status: 'ACTIVE',
            isProAccount: true,
          ),
        );
        await _scrollTo(tester, find.text('Parrainages'));

        expect(find.text('Mon profil PRO'), findsNothing);
        expect(find.text('Passer en compte PRO'), findsNothing);
      },
    );
  });

  // ── Navigation ──────────────────────────────────────────────────────────────

  group('Navigation', () {
    for (final nav in [
      ('FAQ & aide', 'FAQ'),
      ('Réseaux sociaux et tutoriels', 'Community'),
      ('Contacter le support', 'Contact'),
      ('Mes litiges', 'Disputes'),
      ('Mes abonnements', 'Subscriptions'),
      // Sentry FLUTTER-6K : la page n'avait pas d'entrée visible.
      ('Expéditeurs autorisés', 'RecipientInvitations'),
      ('Mon profil public', 'PublicProfile'),
      ('Mes avis reçus', 'Reviews'),
      ('Parrainages', 'Referral'),
      ('Versement mobile money', 'MobileMoneyAccount'),
    ]) {
      testWidgets('« ${nav.$1} » ouvre ${nav.$2}', (tester) async {
        await pumpWith(tester, _dualRoleUser);
        await _scrollTo(tester, find.text(nav.$1));

        await tester.tap(find.text(nav.$1));
        await tester.pumpAndSettle();

        expect(find.text(nav.$2), findsOneWidget);
      });
    }

    // « Recevoir mes paiements » est hors du tableau ci-dessus : c'est la
    // seule entrée conditionnée à l'identité vérifiée. Stripe Connect n'ouvre
    // pas de compte sans elle (422 `kyc-required` côté serveur), et une entrée
    // qui ne mène qu'à un refus vaut moins qu'une entrée qui dit pourquoi.
    testWidgets(
      '« Recevoir mes paiements » ouvre PaymentsOnboarding, identité vérifiée',
      (tester) async {
        await pumpWith(tester, _verifiedUser);
        await _scrollTo(tester, find.text('Recevoir mes paiements'));

        await tester.tap(find.text('Recevoir mes paiements'));
        await tester.pumpAndSettle();

        expect(find.text('PaymentsOnboarding'), findsOneWidget);
      },
    );

    testWidgets(
      '« Recevoir mes paiements » reste visible mais inerte sans identité '
      'vérifiée, et dit ce qu\'il manque',
      (tester) async {
        await pumpWith(tester, _dualRoleUser);
        await _scrollTo(tester, find.text('Recevoir mes paiements'));

        expect(
          find.text('Vérifiez votre identité pour activer'),
          findsOneWidget,
        );

        await tester.tap(find.text('Recevoir mes paiements'));
        await tester.pumpAndSettle();

        expect(find.text('PaymentsOnboarding'), findsNothing);
      },
    );

    // FLUTTER-R5 : raccourci vers Préférences (devise, pays, unités) dans la
    // section ARGENT, au lieu de Moi › ☰ › Paramètres › Préférences.
    testWidgets('« Préférences » de la section ARGENT ouvre Préférences', (
      tester,
    ) async {
      await pumpWith(tester, _dualRoleUser);
      final row = find.byKey(const Key('profile-money-preferences'));
      await _scrollTo(tester, row);
      expect(find.text('Devise, pays, unités'), findsOneWidget);

      await tester.tap(row);
      await tester.pumpAndSettle();

      expect(find.text('PreferencesScreen'), findsOneWidget);
    });

    testWidgets('« Solde » (carte portefeuille) ouvre Wallet', (tester) async {
      await pumpWith(tester, _dualRoleUser);
      await _scrollTo(tester, find.byType(WalletBalanceCard));

      await tester.tap(find.text('Solde'));
      await tester.pumpAndSettle();

      expect(find.text('Wallet'), findsOneWidget);
    });

    testWidgets('« Recharger » sur la carte portefeuille ouvre TopupMethod, '
        'pas Wallet', (tester) async {
      await pumpWith(tester, _dualRoleUser);
      await _scrollTo(tester, find.byType(WalletBalanceCard));

      await tester.tap(find.text('Recharger'));
      await tester.pumpAndSettle();

      expect(find.text('TopupMethod'), findsOneWidget);
      expect(find.text('Wallet'), findsNothing);
    });
  });

  // ── KYC ─────────────────────────────────────────────────────────────────────

  group('Statut KYC dans la section MON COMPTE', () {
    for (final kyc in [
      ('REJECTED', 'Réessayer'),
      ('PENDING', 'En cours'),
      ('NOT_STARTED', 'Vérifier'),
    ]) {
      testWidgets('${kyc.$1} affiche « ${kyc.$2} »', (tester) async {
        // Le statut PENDING affiche un spinner : animation infinie, donc
        // pas de pumpAndSettle sur ce cas.
        final settle = kyc.$1 != 'PENDING';
        await pumpWith(
          tester,
          UserModel(
            id: 'kyc-user',
            firstName: 'Kyc',
            lastName: 'User',
            roles: const ['TRAVELER', 'SENDER'],
            kycStatus: kyc.$1,
            status: 'ACTIVE',
          ),
          settle: settle,
        );
        // « Documents KYC » ouvre la première section : visible sans scroll.
        // On l'exploite pour ce cas, le scroll créant des animations d'entrée
        // dont les timers survivraient à la fin du test.

        expect(find.text(kyc.$2), findsWidgets);
      });
    }

    testWidgets('VERIFIED retire la ligne « Documents d\'identité »', (
      tester,
    ) async {
      await pumpWith(
        tester,
        const UserModel(
          id: 'kyc-user',
          firstName: 'Kyc',
          lastName: 'User',
          roles: ['TRAVELER', 'SENDER'],
          kycStatus: 'VERIFIED',
          status: 'ACTIVE',
        ),
      );

      expect(find.text('Documents d\'identité'), findsNothing);
    });

    testWidgets(
      'nom long + badge PRO : le badge ne passe pas sous le scarabée ni le burger',
      (tester) async {
        // Largeur d'un iPhone 12, où le chevauchement a été vu (build 72) :
        // le fond de la SliverAppBar est dessiné sous ses actions.
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await pumpWith(
          tester,
          const UserModel(
            id: 'kyc-user',
            firstName: 'aboubakar Siriki',
            lastName: 'DIAKITE KONATÉ',
            roles: ['TRAVELER', 'SENDER'],
            kycStatus: 'VERIFIED',
            isProAccount: true,
            status: 'ACTIVE',
          ),
        );

        final badge = tester.getRect(find.text('PRO'));
        final bug = tester.getRect(find.byType(DonyFeedbackButton));
        final menu = tester.getRect(
          find.byKey(const Key('profile-menu-button')),
        );
        expect(badge.overlaps(bug), isFalse, reason: 'badge sous le scarabée');
        expect(badge.overlaps(menu), isFalse, reason: 'badge sous le burger');
        expect(badge.right, lessThanOrEqualTo(bug.left));
      },
    );
  });

  // ── Bannières et suppression de compte ──────────────────────────────────────

  group('Bannières', () {
    testWidgets('PendingDeletionBanner affiché si suppression demandée', (
      tester,
    ) async {
      await pumpWith(tester, _pendingDeletionUser);

      expect(find.byType(PendingDeletionBanner), findsOneWidget);
    });

    testWidgets('PendingDeletionBanner absent si le compte est actif', (
      tester,
    ) async {
      await pumpWith(tester, _dualRoleUser);

      expect(find.byType(PendingDeletionBanner), findsNothing);
    });

    testWidgets('« Annuler la suppression » déclenche ReactivateAccount', (
      tester,
    ) async {
      await pumpWith(tester, _pendingDeletionUser);

      await tester.tap(find.text('Annuler la suppression'));
      await tester.pump();

      verify(() => deletionBloc.add(const ReactivateAccount())).called(1);
    });

    testWidgets('AccountDeletionError affiche une SnackBar', (tester) async {
      whenListen<AuthState>(
        authBloc,
        const Stream.empty(),
        initialState: const AuthAuthenticated(_dualRoleUser),
      );
      whenListen<AccountDeletionState>(
        deletionBloc,
        Stream.value(
          const AccountDeletionError(error: NetworkException('Erreur test')),
        ),
        initialState: const AccountDeletionInitial(),
      );

      await tester.pumpWidget(
        _buildTestHarness(
          authBloc: authBloc,
          deletionBloc: deletionBloc,
          bidBloc: bidBloc,
          announcementBloc: announcementBloc,
          referralBloc: referralBloc,
          walletBloc: walletBloc,
          stripeAccountBloc: stripeAccountBloc,
          businessPrefsBloc: businessPrefsBloc,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  // ── Header ──────────────────────────────────────────────────────────────────

  group('Header', () {
    testWidgets('le titre replié porte l\'avatar', (tester) async {
      await pumpWith(tester, _verifiedUser);

      // Deux avatars vivent sous l'AppBar : celui du header déplié
      // (flexibleSpace) et celui du titre replié.
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(DonyAvatar),
        ),
        findsNWidgets(2),
      );
    });

    testWidgets('coche GP Pro : l\'en-tête et le titre replié la reçoivent', (
      tester,
    ) async {
      await pumpWith(tester, _verifiedUser.copyWith(gpPro: true));

      final avatars = tester.widgetList<DonyAvatar>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(DonyAvatar),
        ),
      );
      expect(avatars, hasLength(2));
      expect(avatars.every((a) => a.gpPro && a.verified && !a.pro), isTrue);
    });

    testWidgets('sans GP Pro : coche inchangée', (tester) async {
      await pumpWith(tester, _verifiedUser);

      final avatars = tester.widgetList<DonyAvatar>(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byType(DonyAvatar),
        ),
      );
      expect(avatars.every((a) => !a.gpPro), isTrue);
    });

    testWidgets('aucune pastille de rôle (modèle additif)', (tester) async {
      await pumpWith(tester, _dualRoleUser);

      expect(find.text('Voyageur'), findsNothing);
      expect(find.text('Expéditeur'), findsNothing);
    });
  });

  // ── Cycle de vie de la session ──────────────────────────────────────────────

  // ── Profil pas encore connu ────────────────────────────────────────────────
  //
  // Au démarrage, `AuthCheckRequested` charge le profil en arrière-plan sans
  // retenir la navigation : l'onglet Moi peut s'ouvrir pendant `AuthLoading`,
  // ou après un `AuthError` quand le téléphone est hors ligne. Dans les deux
  // cas la page ne doit jamais se rendre avec des valeurs de repli
  // (« Utilisateur », « Email manquant »…) : un squelette, jusqu'au profil.

  group('Profil pas encore connu', () {
    Future<void> pumpWithAuth(
      WidgetTester tester, {
      required AuthState initialState,
      Stream<AuthState> stream = const Stream.empty(),
    }) async {
      whenListen<AuthState>(authBloc, stream, initialState: initialState);
      whenListen<AccountDeletionState>(
        deletionBloc,
        const Stream.empty(),
        initialState: const AccountDeletionInitial(),
      );

      await tester.pumpWidget(
        _buildTestHarness(
          authBloc: authBloc,
          deletionBloc: deletionBloc,
          bidBloc: bidBloc,
          announcementBloc: announcementBloc,
          referralBloc: referralBloc,
          walletBloc: walletBloc,
          stripeAccountBloc: stripeAccountBloc,
          businessPrefsBloc: businessPrefsBloc,
        ),
      );
      // Pas de pumpAndSettle : le reflet du squelette est une animation
      // infinie. Voir pumpWith pour la purge des Timers de flutter_animate.
      await tester.pump(const Duration(milliseconds: 600));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    testWidgets(
      'AuthLoading au montage : aucune valeur de repli, aucune section',
      (tester) async {
        await pumpWithAuth(tester, initialState: const AuthLoading());

        expect(find.text('Utilisateur'), findsNothing);
        expect(find.text('Email manquant'), findsNothing);
        expect(find.text('Mon compte'), findsNothing);
        expect(find.text('Argent'), findsNothing);
      },
    );

    testWidgets('AuthLoading au montage : le squelette, avec son reflet', (
      tester,
    ) async {
      await pumpWithAuth(tester, initialState: const AuthLoading());

      expect(find.byType(ProfileScreenSkeleton), findsOneWidget);
      expect(find.byType(DonyShimmer), findsOneWidget);
      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets('AuthError au montage : la silhouette reste, sans reflet, '
        'coiffée de « Réessayer »', (tester) async {
      await pumpWithAuth(
        tester,
        initialState: const AuthError(NetworkException('Hors ligne')),
      );

      expect(find.byType(ProfileScreenSkeleton), findsOneWidget);
      expect(find.byType(DonyShimmer), findsNothing);
      expect(find.text('Profil indisponible'), findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.text('Utilisateur'), findsNothing);
      expect(find.text('Email manquant'), findsNothing);
    });

    testWidgets('« Réessayer » relance le contrôle de session', (tester) async {
      await pumpWithAuth(
        tester,
        initialState: const AuthError(NetworkException('Hors ligne')),
      );

      await tester.tap(find.text('Réessayer'));
      await tester.pump();

      verify(() => authBloc.add(const AuthCheckRequested())).called(1);
    });

    testWidgets('AuthError puis AuthLoading (réessai) : le reflet revient, '
        'la carte « Réessayer » disparaît', (tester) async {
      await pumpWithAuth(
        tester,
        initialState: const AuthError(NetworkException('Hors ligne')),
        stream: Stream.value(const AuthLoading()),
      );

      expect(find.byType(ProfileScreenSkeleton), findsOneWidget);
      expect(find.byType(DonyShimmer), findsOneWidget);
      expect(find.text('Réessayer'), findsNothing);
    });

    testWidgets(
      'AuthLoading puis AuthAuthenticated : le profil remplace le squelette',
      (tester) async {
        await pumpWithAuth(
          tester,
          initialState: const AuthLoading(),
          stream: Stream.value(const AuthAuthenticated(_dualRoleUser)),
        );

        expect(find.byType(ProfileScreenSkeleton), findsNothing);
        expect(find.textContaining('Dual'), findsWidgets);
        expect(find.text('Mon compte'), findsOneWidget);
      },
    );

    testWidgets(
      'profil connu, puis AuthLoading et AuthError d\'une action annexe : '
      'la page garde le profil',
      (tester) async {
        await pumpWithAuth(
          tester,
          initialState: const AuthAuthenticated(_dualRoleUser),
          stream: Stream.fromIterable(const [
            AuthLoading(),
            AuthError(NetworkException('Envoi impossible')),
          ]),
        );

        expect(find.byType(ProfileScreenSkeleton), findsNothing);
        expect(find.text('Réessayer'), findsNothing);
        expect(find.textContaining('Dual'), findsWidgets);
        expect(find.text('Mon compte'), findsOneWidget);
      },
    );
  });

  group('Session', () {
    testWidgets('AuthInitial renvoie vers /auth/method', (tester) async {
      whenListen<AuthState>(
        authBloc,
        Stream.value(const AuthInitial()),
        initialState: const AuthAuthenticated(_dualRoleUser),
      );
      whenListen<AccountDeletionState>(
        deletionBloc,
        const Stream.empty(),
        initialState: const AccountDeletionInitial(),
      );

      await tester.pumpWidget(
        _buildTestHarness(
          authBloc: authBloc,
          deletionBloc: deletionBloc,
          bidBloc: bidBloc,
          announcementBloc: announcementBloc,
          referralBloc: referralBloc,
          walletBloc: walletBloc,
          stripeAccountBloc: stripeAccountBloc,
          businessPrefsBloc: businessPrefsBloc,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AuthMethod'), findsOneWidget);
    });

    testWidgets('AuthProfileUpdated rafraîchit le nom affiché', (tester) async {
      whenListen<AuthState>(
        authBloc,
        Stream.value(
          const AuthProfileUpdated(
            UserModel(
              id: 'user-4',
              firstName: 'Nouveau',
              lastName: 'Nom',
              roles: ['TRAVELER', 'SENDER'],
              kycStatus: 'NOT_STARTED',
              status: 'ACTIVE',
            ),
          ),
        ),
        initialState: const AuthAuthenticated(_dualRoleUser),
      );
      whenListen<AccountDeletionState>(
        deletionBloc,
        const Stream.empty(),
        initialState: const AccountDeletionInitial(),
      );

      await tester.pumpWidget(
        _buildTestHarness(
          authBloc: authBloc,
          deletionBloc: deletionBloc,
          bidBloc: bidBloc,
          announcementBloc: announcementBloc,
          referralBloc: referralBloc,
          walletBloc: walletBloc,
          stripeAccountBloc: stripeAccountBloc,
          businessPrefsBloc: businessPrefsBloc,
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      // Voir pumpWith : purge les Timers de flutter_animate.
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }

      expect(find.textContaining('Nouveau'), findsWidgets);
    });

    // La déconnexion a quitté le bas de page pour la feuille de menu : la
    // page ne porte plus le bouton, c'est le groupe « Menu » qui le couvre.
    testWidgets('la page ne porte plus de bouton « Se déconnecter »', (
      tester,
    ) async {
      await pumpWith(tester, _dualRoleUser);
      await _scrollTo(tester, find.textContaining('Yadony v'));

      expect(find.text('Se déconnecter'), findsNothing);
    });
  });

  // ── Menu du burger ──────────────────────────────────────────────────────────

  group('Menu', () {
    final menuButton = find.byKey(const Key('profile-menu-button'));

    Future<void> openMenu(WidgetTester tester, UserModel user) async {
      await pumpWith(tester, user);
      await tester.tap(menuButton);
      await tester.pumpAndSettle();
    }

    testWidgets('le burger est dans la barre et ouvre la feuille', (
      tester,
    ) async {
      await openMenu(tester, _dualRoleUser);

      // Titre de la feuille du menu + titre de section de la page dessous.
      expect(find.text('Mon compte'), findsNWidgets(2));
      expect(find.byKey(const Key('profile-menu-edit')), findsOneWidget);
      verify(
        () => analyticsService.logEvent(AnalyticsEvents.profileMenuOpened),
      ).called(1);
    });

    // Le menu ne redit jamais une tuile de l'écran : ce qu'il prend, la page
    // le perd. Paramètres et le crayon d'édition n'existent plus qu'ici.
    testWidgets('la page ne porte plus « Paramètres » ni le crayon', (
      tester,
    ) async {
      await pumpWith(tester, _dualRoleUser);
      await _scrollTo(tester, find.text('Aide'));

      expect(find.text('Paramètres'), findsNothing);
      expect(find.bySemanticsLabel('Modifier le profil'), findsNothing);
    });

    for (final nav in [
      (
        'profile-menu-edit',
        'EditProfile',
        AnalyticsEvents.profileMenuEditOpened,
      ),
      (
        'profile-menu-settings',
        'Settings',
        AnalyticsEvents.profileMenuSettingsOpened,
      ),
      (
        'profile-menu-export',
        'DataSettings',
        AnalyticsEvents.profileMenuExportOpened,
      ),
      ('profile-menu-gp-pro', 'GpPro', AnalyticsEvents.profileMenuGpProOpened),
    ]) {
      testWidgets('« ${nav.$1} » ouvre ${nav.$2} et trace ${nav.$3}', (
        tester,
      ) async {
        await openMenu(tester, _dualRoleUser);

        await tester.tap(find.byKey(Key(nav.$1)));
        await tester.pumpAndSettle();

        expect(find.text(nav.$2), findsOneWidget);
        verify(() => analyticsService.logEvent(nav.$3)).called(1);
      });
    }

    testWidgets('retour de « GP Pro » du menu : le statut GP Pro est '
        'signalé (la ligne du Profil se relit)', (tester) async {
      await openMenu(tester, _dualRoleUser);
      await tester.tap(find.byKey(const Key('profile-menu-gp-pro')));
      await tester.pumpAndSettle();
      expect(find.text('GpPro'), findsOneWidget);
      final before = gpProStatusChanged.value;

      GoRouter.of(tester.element(find.text('GpPro'))).pop();
      await tester.pumpAndSettle();

      expect(gpProStatusChanged.value, before + 1);
    });

    testWidgets(
      '« Se déconnecter » confirme puis déclenche AuthLogoutRequested',
      (tester) async {
        await openMenu(tester, _dualRoleUser);

        await tester.tap(find.byKey(const Key('profile-menu-logout')));
        await tester.pumpAndSettle();
        // Le dialogue de confirmation, inchangé.
        expect(find.text('Se déconnecter ?'), findsOneWidget);
        await tester.tap(find.text('Se déconnecter').last);
        await tester.pumpAndSettle();

        verify(() => authBloc.add(const AuthLogoutRequested())).called(1);
        verify(
          () => analyticsService.logEvent(
            AnalyticsEvents.profileMenuLogoutTapped,
          ),
        ).called(1);
      },
    );

    testWidgets('anglais : le dialogue de déconnexion affiche "Sign out?"', (
      tester,
    ) async {
      useEnglish();
      await openMenu(tester, _dualRoleUser);

      await tester.tap(find.byKey(const Key('profile-menu-logout')));
      await tester.pumpAndSettle();

      expect(find.text('Sign out?'), findsOneWidget);
      expect(
        find.text("You'll need to sign in again to continue."),
        findsOneWidget,
      );
      await tester.tap(find.text('Sign out').last);
      await tester.pumpAndSettle();

      verify(() => authBloc.add(const AuthLogoutRequested())).called(1);
    });

    testWidgets('« Supprimer mon compte » ouvre la feuille de suppression', (
      tester,
    ) async {
      await openMenu(tester, _dualRoleUser);

      await tester.tap(find.byKey(const Key('profile-menu-delete')));
      await tester.pumpAndSettle();

      // Titre de `DeleteAccountBottomSheet`, réutilisée telle quelle.
      expect(find.text('Supprimer mon compte'), findsOneWidget);
      verify(
        () =>
            analyticsService.logEvent(AnalyticsEvents.profileMenuDeleteOpened),
      ).called(1);
    });

    // Suppression déjà demandée : la bannière propose la réactivation, le
    // menu ne redemande pas la suppression.
    testWidgets('suppression en cours : l\'entrée « Supprimer » disparaît', (
      tester,
    ) async {
      await openMenu(tester, _pendingDeletionUser);

      expect(find.byKey(const Key('profile-menu-logout')), findsOneWidget);
      expect(find.byKey(const Key('profile-menu-delete')), findsNothing);
    });
  });

  group('roue des récompenses', () {
    late MockRewardsRepository rewards;
    late WheelsCubit wheels;

    setUp(() {
      rewards = MockRewardsRepository();
      wheels = WheelsCubit(rewards, RecordingAnalytics());
      addTearDown(wheels.close);
    });

    testWidgets('ouverte : ses deux lignes dans « Mes avantages »', (
      tester,
    ) async {
      when(rewards.getWheels).thenAnswer((_) async => overviewOf());
      await pumpWith(tester, _dualRoleUser, wheels: wheels);
      await _scrollTo(tester, find.byKey(const Key('profile-rewards')));
      expect(
        find.descendant(
          of: find.byType(ProfileAdvantagesSection),
          matching: find.byKey(const Key('profile-wheel')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('back ancien : le profil s\'affiche sans elle', (tester) async {
      when(rewards.getWheels).thenThrow(const NotFoundException());
      await pumpWith(tester, _dualRoleUser, wheels: wheels);
      await _scrollTo(tester, find.text('Parrainages'));
      expect(find.byKey(const Key('profile-wheel')), findsNothing);
      expect(find.byKey(const Key('profile-rewards')), findsNothing);
    });
  });
}
