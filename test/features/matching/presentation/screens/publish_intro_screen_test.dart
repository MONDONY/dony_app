import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/models/connect_account_status.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/form_draft_store.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/auth/data/repositories/auth_repository.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_screen.dart';
import 'package:dony/features/matching/presentation/screens/publish_intro_screen.dart';
import 'package:dony/features/package_request/bloc/package_request_form_draft.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:dony/features/publish_gate/bloc/publish_gate_cubit.dart';
import 'package:dony/features/publish_gate/data/models/publish_commitments.dart';
import 'package:dony/features/publish_gate/data/repositories/publish_commitment_repository.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/traveler_status/bloc/traveler_status_cubit.dart';
import 'package:dony/features/traveler_status/data/publishing_eligibility.dart';
import 'package:dony/features/traveler_status/data/traveler_status.dart';
import 'package:dony/features/traveler_status/data/traveler_status_repository.dart';
import 'package:dony/features/traveler_status/presentation/publish_blocked_screen.dart';
import 'package:dony/features/trip_templates/data/models/trip_template.dart';
import 'package:dony/features/trip_templates/data/repositories/trip_template_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/form_draft_test_doubles.dart';
import '../../../../helpers/l10n_test_helpers.dart';
import '../../../publish_gate/publish_gate_fixtures.dart';

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockStripeAccountBloc
    extends MockBloc<StripeAccountEvent, StripeAccountState>
    implements StripeAccountBloc {}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockCommitments extends Mock implements PublishCommitmentRepository {}

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

class _MockRequests extends Mock implements PackageRequestRepository {}

class _MockTemplates extends Mock implements TripTemplateRepository {}

class _MockTravelerStatus extends Mock implements TravelerStatusRepository {}

UserModel _user({required String kycStatus}) => UserModel.fromJson({
  'id': 'u1',
  'roles': const ['SENDER', 'TRAVELER'],
  'kycStatus': kycStatus,
});

late List<String> visited;
late List<Object?> extras;
late _MockCommitments _commitmentRepo;
late _MockTravelerStatus _statusRepo;

Future<void> _pump(
  WidgetTester tester, {
  required PublishIntroRole role,
  required String kycStatus,
  String stripeStatus = 'ONBOARDING_COMPLETE',
  bool connectAvailable = true,
  bool commitmentRequired = true,
  Map<String, dynamic>? localDraft,
  List<Object> serverDrafts = const [],
  List<TripTemplate> tripTemplates = const [],
  AuthRepository? authRepository,
  bool resumeLocalDraft = false,
  Size screen = const Size(900, 1800),
}) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);

  if (!getIt.isRegistered<AnalyticsService>()) {
    final analytics = _MockAnalyticsService();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    getIt.registerLazySingleton<AnalyticsService>(() => analytics);
  }
  addTearDown(getIt.reset);
  if (authRepository != null) {
    getIt.registerSingleton<AuthRepository>(authRepository);
  }

  _commitmentRepo = _MockCommitments();
  when(() => _commitmentRepo.fetch()).thenAnswer(
    (_) async => commitments(
      travelerRequired: commitmentRequired,
      senderRequired: commitmentRequired,
    ),
  );
  when(() => _commitmentRepo.accept(any(), any())).thenAnswer((_) async {});
  final store = testFormDraftStore();
  if (localDraft != null) {
    await store.save(
      role == PublishIntroRole.trip
          ? FormDraftKind.trip
          : FormDraftKind.packageRequest,
      localDraft,
    );
  }
  final announcements = _MockAnnouncements();
  when(() => announcements.getMyAnnouncements()).thenAnswer(
    (_) async => (
      announcements: serverDrafts.whereType<AnnouncementModel>().toList(),
      totalElements: 0,
    ),
  );
  final requests = _MockRequests();
  when(() => requests.findMine(size: any(named: 'size'))).thenAnswer(
    (_) async => PackageRequestPage(
      content: serverDrafts.whereType<PackageRequest>().toList(),
      totalElements: 0,
      page: 0,
      size: 50,
    ),
  );
  final templates = _MockTemplates();
  when(() => templates.getAll()).thenAnswer((_) async => tripTemplates);
  _statusRepo = _MockTravelerStatus();
  when(() => _statusRepo.checkEligibility()).thenAnswer(
    // Toujours à la limite : l'aiguillage ne doit pas le lire.
    (_) async => (
      eligibility: const PublishingEligibility(
        allowed: false,
        reason: PublishingReason.limitReached,
        limit: 4,
        used: 4,
        travelerStatus: TravelerStatus.individual,
      ),
      failureCode: null,
    ),
  );
  getIt
    ..registerSingleton<TravelerStatusRepository>(_statusRepo)
    ..registerFactory<TravelerStatusCubit>(
      () => TravelerStatusCubit(_statusRepo, getIt<AnalyticsService>()),
    );
  getIt.registerFactoryParam<PublishGateCubit, PublishCommitmentRole, void>(
    (r, _) => PublishGateCubit(
      role: r,
      commitments: _commitmentRepo,
      drafts: store,
      announcements: announcements,
      packageRequests: requests,
      templates: templates,
      analytics: getIt<AnalyticsService>(),
    ),
  );

  visited = [];
  extras = [];
  final authBloc = _MockAuthBloc();
  when(() => authBloc.isClosed).thenReturn(false);
  when(
    () => authBloc.state,
  ).thenReturn(AuthAuthenticated(_user(kycStatus: kycStatus)));

  final stripeBloc = _MockStripeAccountBloc();
  when(() => stripeBloc.state).thenReturn(
    StripeAccountReady(
      ConnectAccountStatus.fromJson({
        'stripeAccountStatus': stripeStatus,
        'connectAvailableInCountry': connectAvailable,
      }),
    ),
  );

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => MultiBlocProvider(
          providers: [
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<StripeAccountBloc>.value(value: stripeBloc),
          ],
          child: PublishIntroScreen(
            role: role,
            resumeLocalDraft: resumeLocalDraft,
          ),
        ),
      ),
      GoRoute(
        path: '/connect/onboarding/intro',
        builder: (_, _) {
          visited.add('/connect/onboarding/intro');
          return const Scaffold(body: Text('Onboarding Stripe'));
        },
      ),
      GoRoute(
        path: '/legal/terms',
        builder: (_, _) {
          visited.add('/legal/terms');
          return const Scaffold(body: Text('CGU'));
        },
      ),
      GoRoute(
        path: '/trips/create',
        builder: (_, state) {
          visited.add('/trips/create');
          extras.add(state.extra);
          return const Scaffold(body: Text('Formulaire trajet'));
        },
      ),
      GoRoute(
        path: '/package-requests/new',
        builder: (_, state) {
          visited.add('/package-requests/new');
          extras.add(state.extra);
          return const Scaffold(body: Text('Wizard colis'));
        },
      ),
      GoRoute(
        path: '/announcements/:id/trip',
        builder: (_, state) {
          visited.add('/announcements/${state.pathParameters['id']}/trip');
          return const Scaffold(body: Text('Trajet brouillon'));
        },
      ),
      GoRoute(
        path: '/package-requests/:id',
        builder: (_, state) {
          visited.add('/package-requests/${state.pathParameters['id']}');
          return const Scaffold(body: Text('Demande brouillon'));
        },
      ),
      GoRoute(
        path: '/announcements/trips',
        builder: (_, state) {
          visited.add(state.uri.toString());
          return const Scaffold(body: Text('Mes trajets'));
        },
      ),
      GoRoute(
        path: '/trips/publish-blocked',
        builder: (_, state) {
          final args = state.extra! as PublishBlockedArgs;
          return PublishBlockedScreen(
            eligibility: args.eligibility,
            source: args.source,
          );
        },
      ),
      GoRoute(
        path: '/profile/gp-pro',
        builder: (context, _) => Scaffold(
          body: TextButton(
            onPressed: context.pop,
            child: const Text('Formulaire GP Pro'),
          ),
        ),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) {
          visited.add('/home');
          return const Scaffold(body: Text('Accueil'));
        },
      ),
    ],
  );

  await tester.pumpWidget(
    MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
  );
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Coche la case des engagements, tout en bas de l'écran.
/// Textes d'engagements : `Text.rich` (segments en gras), invisibles à
/// `find.text`.
Finder _rich(String fragment) =>
    find.textContaining(fragment, findRichText: true);

Future<void> _check(WidgetTester tester) async {
  final box = find.byKey(const Key('publish-commitment-checkbox'));
  await tester.ensureVisible(box);
  await tester.pumpAndSettle();
  await tester.tap(box);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => registerFallbackValue(PublishCommitmentRole.traveler));

  group('PublishIntroScreen — limite mensuelle de trajets', () {
    testWidgets('à la limite : l\'écran de blocage ne s\'ouvre pas, le '
        'voyageur arrive aux engagements puis au formulaire', (tester) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Vous ne pouvez plus créer de trajet ce mois-ci'),
        findsNothing,
      );
      expect(visited, contains('/trips/create'));
      verifyNever(() => _statusRepo.checkEligibility());
    });

    testWidgets('à la limite, engagements à accepter : ils s\'affichent', (
      tester,
    ) async {
      await _pump(tester, role: PublishIntroRole.trip, kycStatus: 'VERIFIED');
      await tester.pumpAndSettle();

      expect(find.text('Vos engagements de voyageur'), findsOneWidget);
      expect(
        find.text('Limite de 4 trajets atteinte ce mois-ci'),
        findsNothing,
      );
      verifyNever(() => _statusRepo.checkEligibility());
    });
  });

  group('PublishIntroScreen — trajet', () {
    testWidgets(
      'vérifié : titre, engagements voyageur, callout vert, Continuer',
      (tester) async {
        await _pump(tester, role: PublishIntroRole.trip, kycStatus: 'VERIFIED');

        expect(find.text('Publier un trajet'), findsOneWidget);
        expect(find.text('Vos engagements de voyageur'), findsOneWidget);
        expect(find.textContaining('Identité vérifiée'), findsOneWidget);
        expect(find.text('Continuer'), findsOneWidget);
        expect(find.text('Vérifier mon identité'), findsNothing);
      },
    );

    group('identité non vérifiée : plus de blocage avant le formulaire', () {
      testWidgets('engagements à accepter : information discrète, case et '
          'Continuer, puis formulaire', (tester) async {
        final repo = _MockAuthRepository();
        await _pump(
          tester,
          role: PublishIntroRole.trip,
          kycStatus: 'NOT_STARTED',
          authRepository: repo,
        );

        expect(
          find.descendant(
            of: find.byKey(const Key('publish-intro-kyc-notice')),
            matching: _rich(
              'Vous vérifierez votre identité avant de publier, en 2 minutes.',
            ),
          ),
          findsOneWidget,
        );
        expect(find.text('Vérifier mon identité'), findsNothing);
        expect(find.text('Continuer'), findsOneWidget);
        expect(find.textContaining('Identité vérifiée'), findsNothing);

        await _check(tester);
        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();

        expect(visited, ['/trips/create']);
        // L'identité n'est plus relue ici : elle l'est au clic sur Publier.
        verifyNever(() => repo.getProfile());
      });

      testWidgets('engagements déjà acceptés : formulaire direct', (
        tester,
      ) async {
        await _pump(
          tester,
          role: PublishIntroRole.trip,
          kycStatus: 'NOT_STARTED',
          commitmentRequired: false,
        );
        await tester.pumpAndSettle();

        expect(visited, ['/trips/create']);
      });

      testWidgets('colis, PENDING : information et formulaire', (tester) async {
        await _pump(
          tester,
          role: PublishIntroRole.parcel,
          kycStatus: 'PENDING',
        );
        expect(
          find.byKey(const Key('publish-intro-kyc-notice')),
          findsOneWidget,
        );
        await _check(tester);
        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();
        expect(visited, ['/package-requests/new']);
      });

      testWidgets('retour de la vérification (resume=kyc) : le brouillon '
          'gardé se rouvre sans la feuille des brouillons', (tester) async {
        await _pump(
          tester,
          role: PublishIntroRole.trip,
          kycStatus: 'VERIFIED',
          commitmentRequired: false,
          localDraft: const {
            'step': 2,
            'departureCity': 'Paris',
            'kycGate': true,
          },
          serverDrafts: [tripFixture()],
          resumeLocalDraft: true,
        );
        await tester.pumpAndSettle();

        expect(visited, ['/trips/create']);
        final args = extras.single! as CreateTripArgs;
        expect(args.resumeDraft?.departureCity, 'Paris');
        expect(args.fromKycGate, isTrue);
      });

      testWidgets('colis, resume=kyc : le brouillon gardé passe au wizard', (
        tester,
      ) async {
        await _pump(
          tester,
          role: PublishIntroRole.parcel,
          kycStatus: 'VERIFIED',
          commitmentRequired: false,
          localDraft: const {
            'step': 2,
            'departureCity': 'Lyon',
            'kycGate': true,
          },
          resumeLocalDraft: true,
        );
        await tester.pumpAndSettle();

        expect(visited, ['/package-requests/new']);
        final resume = extras.single! as PackageRequestDraftResume;
        expect(resume.data['kycGate'], isTrue);
      });

      testWidgets('resume=kyc sans brouillon local : aiguillage habituel', (
        tester,
      ) async {
        await _pump(
          tester,
          role: PublishIntroRole.trip,
          kycStatus: 'VERIFIED',
          commitmentRequired: false,
          resumeLocalDraft: true,
        );
        await tester.pumpAndSettle();
        expect(visited, ['/trips/create']);
        expect((extras.single! as CreateTripArgs).resumeDraft, isNull);
      });
    });

    testWidgets(
      'vérifié : Continuer grisé tant que la case n\'est pas cochée',
      (tester) async {
        await _pump(tester, role: PublishIntroRole.trip, kycStatus: 'VERIFIED');

        expect(
          find.text(
            'J\'ai lu et j\'ai pris connaissance de mes engagements en tant '
            'que voyageur.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('publish-commitment-locked')),
          findsNothing,
        );
        await tester.tap(find.text('Continuer'));
        await tester.pumpAndSettle();
        expect(visited, isEmpty);
        verifyNever(() => _commitmentRepo.accept(any(), any()));
      },
    );

    testWidgets('vérifié : case cochée puis Continuer enregistre l\'accord et '
        'ouvre le formulaire de trajet', (tester) async {
      await _pump(tester, role: PublishIntroRole.trip, kycStatus: 'VERIFIED');

      await _check(tester);
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      verify(
        () => _commitmentRepo.accept(PublishCommitmentRole.traveler, '2026-10'),
      ).called(1);
      expect(visited, ['/trips/create']);
      expect(extras.single, isA<CreateTripArgs>());
      expect((extras.single! as CreateTripArgs).resumeDraft, isNull);
    });

    testWidgets('engagements déjà acceptés : écran sauté, formulaire direct', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
      );
      await tester.pumpAndSettle();

      expect(visited, ['/trips/create']);
      expect(find.text('Vos engagements de voyageur'), findsNothing);
    });

    testWidgets('texte mis à jour (409) : message et case décochée', (
      tester,
    ) async {
      await _pump(tester, role: PublishIntroRole.trip, kycStatus: 'VERIFIED');
      when(() => _commitmentRepo.accept(any(), any())).thenThrow(
        const ConflictException('x', code: 'publish-commitment-outdated'),
      );

      await _check(tester);
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Vos engagements ont été mis à jour. Relisez-les avant de continuer.',
        ),
        findsOneWidget,
      );
      expect(visited, isEmpty);
      // Case décochée : il faut accepter de nouveau le texte mis à jour.
      expect(
        tester
            .widget<DonyCheckbox>(
              find.byKey(const Key('publish-commitment-checkbox')),
            )
            .value,
        isFalse,
      );
    });

    testWidgets('accord non enregistré : message, on reste sur l\'écran', (
      tester,
    ) async {
      await _pump(tester, role: PublishIntroRole.trip, kycStatus: 'VERIFIED');
      when(
        () => _commitmentRepo.accept(any(), any()),
      ).thenThrow(const NetworkException('x'));

      await _check(tester);
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Votre accord n\'a pas pu être enregistré'),
        findsOneWidget,
      );
      expect(visited, isEmpty);
    });

    testWidgets('plus de rappel Stripe : « Aucune carte à enregistrer » à la '
        'place, même compte non configuré', (tester) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        stripeStatus: 'NOT_CREATED',
      );

      expect(find.text('Activez les paiements par carte'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('publish-intro-no-card')),
          matching: _rich('Aucune carte à enregistrer pour publier.'),
        ),
        findsOneWidget,
      );
      expect(visited, isNot(contains('/connect/onboarding/intro')));
    });
  });

  group('PublishIntroScreen — colis', () {
    testWidgets('vérifié : titre, engagements expéditeur, Continuer', (
      tester,
    ) async {
      await _pump(tester, role: PublishIntroRole.parcel, kycStatus: 'VERIFIED');

      expect(find.text('Publier un colis'), findsOneWidget);
      expect(find.text('Vos engagements d\'expéditeur'), findsOneWidget);
      expect(find.text('Continuer'), findsOneWidget);
      expect(find.text('Activez les paiements par carte'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const Key('publish-intro-no-card')),
          matching: _rich('Rien à payer pour publier.'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('vérifié : case cochée puis Continuer ouvre le wizard', (
      tester,
    ) async {
      await _pump(tester, role: PublishIntroRole.parcel, kycStatus: 'VERIFIED');

      expect(
        find.text(
          'J\'ai lu et j\'ai pris connaissance de mes engagements en tant '
          'qu\'expéditeur.',
        ),
        findsOneWidget,
      );
      await _check(tester);
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      verify(
        () => _commitmentRepo.accept(PublishCommitmentRole.sender, '2026-10'),
      ).called(1);
      expect(visited, ['/package-requests/new']);
      expect(extras.single, isNull);
    });
  });

  group('PublishIntroScreen — feuille des brouillons', () {
    testWidgets('trajet : brouillon local et brouillon serveur proposés', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        localDraft: {
          'step': 1,
          'departureCity': 'Marseille',
          'arrivalCity': 'Douala',
        },
        serverDrafts: [tripFixture(id: 'srv')],
      );
      await tester.pumpAndSettle();

      expect(find.text('Terminer un trajet commencé ?'), findsOneWidget);
      expect(find.textContaining('Marseille → Douala'), findsOneWidget);
      expect(find.textContaining('étape 2 sur 3'), findsOneWidget);
      expect(find.textContaining('Paris → Dakar'), findsOneWidget);
      expect(find.text('Brouillon complet, prêt à publier'), findsOneWidget);
      expect(find.text('Créer un nouveau trajet'), findsOneWidget);
    });

    testWidgets('drafts sheet shows étape 7 sur 9 for a wizard draft', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        localDraft: {
          'step': 6,
          'wizard': true,
          'wizardVersion': 2,
          'wizardData': {'departureCity': 'Marseille', 'arrivalCity': 'Douala'},
          'departureCity': 'Marseille',
          'arrivalCity': 'Douala',
        },
        serverDrafts: [tripFixture(id: 'srv')],
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('étape 7 sur 9'), findsOneWidget);

      await tester.tap(find.byKey(const Key('publish-draft-local')));
      await tester.pumpAndSettle();
      final args = extras.single! as CreateTripArgs;
      expect(args.resumeDraft?.wizard, isTrue);
      expect(args.resumeDraft?.step, 6);
      expect(args.resumeDraft?.wizardData?['arrivalCity'], 'Douala');
    });

    testWidgets('a six-screen wizard draft is placed on its new screen', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        // Enregistré avant les neuf écrans, à l'ancien écran 4 « kilos et
        // prix » : rouvert sur l'écran des kilos, le 5e.
        localDraft: {
          'step': 3,
          'wizard': true,
          'wizardData': {'departureCity': 'Marseille', 'arrivalCity': 'Douala'},
          'departureCity': 'Marseille',
          'arrivalCity': 'Douala',
        },
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('étape 5 sur 9'), findsOneWidget);

      await tester.tap(find.byKey(const Key('publish-draft-local')));
      await tester.pumpAndSettle();
      final args = extras.single! as CreateTripArgs;
      expect(args.resumeDraft?.step, 4);
      expect(args.resumeDraft?.legacyWizardSteps, isTrue);
    });

    testWidgets('trajet : terminer le brouillon local le recharge', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        localDraft: {'step': 1, 'departureCity': 'Marseille'},
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('publish-draft-local')));
      await tester.pumpAndSettle();

      expect(visited, ['/trips/create']);
      final args = extras.single! as CreateTripArgs;
      expect(args.resumeDraft?.departureCity, 'Marseille');
      expect(args.resumeDraft?.step, 1);
    });

    testWidgets('trajet : brouillon serveur ouvre sa fiche', (tester) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        serverDrafts: [tripFixture(id: 'srv')],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('publish-draft-server')));
      await tester.pumpAndSettle();

      expect(visited, ['/announcements/srv/trip']);
    });

    testWidgets(
      'trajet : « Créer un nouveau trajet » ouvre un formulaire vide',
      (tester) async {
        await _pump(
          tester,
          role: PublishIntroRole.trip,
          kycStatus: 'VERIFIED',
          commitmentRequired: false,
          localDraft: {'step': 0, 'departureCity': 'Lyon'},
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('publish-drafts-new')));
        await tester.pumpAndSettle();

        expect(visited, ['/trips/create']);
        expect((extras.single! as CreateTripArgs).resumeDraft, isNull);
      },
    );

    testWidgets('trajet : un modèle seul suffit à proposer la feuille', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        tripTemplates: [templateFixture(label: 'Navette Dakar')],
      );
      await tester.pumpAndSettle();

      expect(find.text("Partir d'un modèle ?"), findsOneWidget);
      expect(find.text('Navette Dakar'), findsOneWidget);

      await tester.tap(find.byKey(const Key('publish-template-tpl-1')));
      await tester.pumpAndSettle();

      expect(visited, ['/trips/create']);
      final args = extras.single! as CreateTripArgs;
      expect(args.template?.id, 'tpl-1');
      expect(args.resumeDraft, isNull);
    });

    testWidgets('trajet : une série tient sur une ligne et ouvre Mes trajets', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        serverDrafts: [
          tripFixture(
            id: 's1',
            seriesId: 'serie',
            departureDate: DateTime(2026, 11, 27),
          ),
          tripFixture(
            id: 's2',
            seriesId: 'serie',
            departureDate: DateTime(2026, 12, 4),
          ),
        ],
        tripTemplates: [templateFixture()],
      );
      await tester.pumpAndSettle();

      expect(find.text('Paris → Dakar · 2 dates'), findsOneWidget);
      expect(find.text('Brouillons prêts à publier'), findsOneWidget);
      expect(find.byKey(const Key('publish-draft-server')), findsNothing);
      expect(find.byKey(const Key('publish-template-tpl-1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('publish-draft-series')));
      await tester.pumpAndSettle();

      expect(visited, ['/announcements/trips?filter=draft']);
    });

    testWidgets('feuille fermée sans choix (écran sauté) : retour', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        localDraft: {'step': 0},
      );
      await tester.pumpAndSettle();

      expect(find.text('Ville à choisir → Ville à choisir'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(visited, ['/home']);
    });

    testWidgets('colis : terminer le brouillon local le transmet au wizard', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.parcel,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        localDraft: {'step': 1, 'departureCity': 'Paris'},
        serverDrafts: [requestFixture(id: 'r9')],
      );
      await tester.pumpAndSettle();

      expect(find.text('Terminer une demande commencée ?'), findsOneWidget);
      expect(find.text('Créer une nouvelle demande'), findsOneWidget);
      await tester.tap(find.byKey(const Key('publish-draft-local')));
      await tester.pumpAndSettle();

      expect(visited, ['/package-requests/new']);
      expect(
        (extras.single! as PackageRequestDraftResume).data['departureCity'],
        'Paris',
      );
    });

    testWidgets('colis : brouillon serveur ouvre « Ma demande »', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.parcel,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        serverDrafts: [requestFixture(id: 'r9')],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('publish-draft-server')));
      await tester.pumpAndSettle();

      expect(visited, ['/package-requests/r9']);
    });

    testWidgets('colis : « Créer une nouvelle demande » ouvre le wizard vide', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.parcel,
        kycStatus: 'VERIFIED',
        commitmentRequired: false,
        serverDrafts: [requestFixture(id: 'r9')],
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('publish-drafts-new')));
      await tester.pumpAndSettle();

      expect(visited, ['/package-requests/new']);
      expect(extras.single, isNull);
    });

    testWidgets('après l\'écran des engagements : feuille fermée, on y reste', (
      tester,
    ) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        serverDrafts: [tripFixture(id: 'srv')],
      );
      await _check(tester);
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(find.text('Terminer un trajet commencé ?'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(visited, isEmpty);
      expect(find.text('Vos engagements de voyageur'), findsOneWidget);
    });
  });

  group('PublishIntroScreen — 15 engagements par rôle (CGU)', () {
    testWidgets('voyageur : trois blocs, 15 engagements numérotés, renvois '
        'aux articles des CGU', (tester) async {
      await _pump(tester, role: PublishIntroRole.trip, kycStatus: 'VERIFIED');

      expect(find.text('Avant de partir'), findsOneWidget);
      expect(find.text('Pendant le transport'), findsOneWidget);
      expect(find.text('Paiement, litiges et impôts'), findsOneWidget);
      expect(
        _rich('En publiant, vous vous engagez à respecter les CGU de Yadony'),
        findsOneWidget,
      );
      expect(_rich('en 15 points'), findsOneWidget);
      for (final fragment in [
        'Publier des informations exactes',
        'Lire la déclaration complète',
        'Scanner chaque étape',
        'responsable du colis',
        'commission Yadony',
        'tranche sur preuves',
        'Déclarer vos revenus',
        'intermédiaire, pas un transporteur',
      ]) {
        expect(_rich(fragment), findsOneWidget, reason: fragment);
      }
      // Numérotation à la suite d'un bloc à l'autre.
      for (final n in ['1', '5', '6', '10', '11', '15']) {
        expect(find.text(n), findsOneWidget, reason: 'numéro $n');
      }
      expect(_rich('Art.\u00a012bis'), findsOneWidget);
    });

    testWidgets('expéditeur : trois blocs et 15 engagements', (tester) async {
      await _pump(tester, role: PublishIntroRole.parcel, kycStatus: 'VERIFIED');

      expect(find.text('Votre colis'), findsOneWidget);
      expect(find.text('Remise et livraison'), findsOneWidget);
      expect(find.text('Responsabilité et litiges'), findsOneWidget);
      for (final fragment in [
        'contenus licites',
        'objet interdit',
        '500 € maximum',
        'avertissement sur les produits interdits',
        'sous 48 h après la livraison',
        'garantie est limitée',
        '3 litiges sans preuve',
      ]) {
        expect(_rich(fragment), findsOneWidget, reason: fragment);
      }
      expect(find.text('15'), findsOneWidget);
    });

    testWidgets('liste qui tient sur un écran : la case est débloquée tout de '
        'suite', (tester) async {
      await _pump(tester, role: PublishIntroRole.trip, kycStatus: 'VERIFIED');

      expect(find.byKey(const Key('publish-commitment-locked')), findsNothing);
      expect(
        find.byKey(const Key('publish-commitment-checkbox')),
        findsOneWidget,
      );
    });

    testWidgets('petit écran : case verrouillée, « Continuer » grisé, case '
        'débloquée et mesurée en bas de liste', (tester) async {
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        screen: const Size(360, 640),
      );

      expect(
        find.byKey(const Key('publish-commitment-locked')),
        findsOneWidget,
      );
      expect(_rich('Faites défiler jusqu\'en bas'), findsOneWidget);
      expect(_rich('15 engagements'), findsOneWidget);
      expect(
        find.byKey(const Key('publish-commitment-checkbox')),
        findsNothing,
      );
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      verifyNever(() => _commitmentRepo.accept(any(), any()));

      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -6000),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('publish-commitment-locked')), findsNothing);
      expect(
        find.byKey(const Key('publish-commitment-checkbox')),
        findsOneWidget,
      );
      verify(
        () => getIt<AnalyticsService>().logEvent(
          AnalyticsEvents.publishCommitmentsListRead,
          properties: {'role': 'traveler'},
        ),
      ).called(1);

      await _check(tester);
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      verify(
        () => _commitmentRepo.accept(PublishCommitmentRole.traveler, '2026-10'),
      ).called(1);
    });

    testWidgets('« Lire les CGU en entier » ouvre les CGU', (tester) async {
      await _pump(tester, role: PublishIntroRole.parcel, kycStatus: 'VERIFIED');

      await tester.ensureVisible(
        find.byKey(const Key('publish-intro-terms-link')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('publish-intro-terms-link')));
      await tester.pumpAndSettle();

      expect(visited, contains('/legal/terms'));
    });

    testWidgets('anglais, expéditeur : blocs, engagements et case verrouillée '
        'traduits', (tester) async {
      useEnglish();
      await _pump(
        tester,
        role: PublishIntroRole.parcel,
        kycStatus: 'VERIFIED',
        screen: const Size(360, 640),
      );

      expect(find.text('Your parcel'), findsOneWidget);
      expect(_rich('Only send lawful contents'), findsOneWidget);
      expect(_rich('Scroll to the bottom'), findsOneWidget);
      expect(_rich('15 commitments'), findsOneWidget);
    });
  });

  group('PublishIntroScreen — English', () {
    testWidgets('trajet, vérifié : titre et bouton traduits', (tester) async {
      useEnglish();
      await _pump(tester, role: PublishIntroRole.trip, kycStatus: 'VERIFIED');

      expect(find.text('Post a trip'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('trajet : « No card to save » et blocs traduits', (
      tester,
    ) async {
      useEnglish();
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'VERIFIED',
        stripeStatus: 'NOT_CREATED',
      );

      expect(find.text('Activate card payments'), findsNothing);
      expect(_rich('No card to save to post.'), findsOneWidget);
      expect(find.text('Before you leave'), findsOneWidget);
      expect(find.text('Payment, disputes and taxes'), findsOneWidget);
      expect(_rich('Read the full terms of use'), findsOneWidget);
    });

    testWidgets('colis, vérifié : titre traduit', (tester) async {
      useEnglish();
      await _pump(tester, role: PublishIntroRole.parcel, kycStatus: 'VERIFIED');

      expect(find.text('Post a parcel'), findsOneWidget);
    });

    testWidgets('trajet, non vérifié : information traduite', (tester) async {
      useEnglish();
      await _pump(
        tester,
        role: PublishIntroRole.trip,
        kycStatus: 'NOT_STARTED',
      );

      expect(
        _rich(
          "You'll verify your identity before posting. It takes 2 minutes.",
        ),
        findsOneWidget,
      );
    });
  });
}
