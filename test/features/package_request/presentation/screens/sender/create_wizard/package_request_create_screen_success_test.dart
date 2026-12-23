import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:dony/core/config/pro_flag.dart';
import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/form_draft_cubit.dart';
import 'package:dony/core/storage/form_draft_store.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/data/city_repository.dart';
import 'package:dony/features/kyc/bloc/kyc_bloc.dart';
import 'package:dony/features/kyc/bloc/kyc_event.dart';
import 'package:dony/features/kyc/bloc/kyc_state.dart';
import 'package:dony/features/matching/data/models/transport_mode.dart';
import 'package:dony/features/package_request/bloc/package_request_form_bloc.dart';
import 'package:dony/features/package_request/bloc/package_request_form_draft.dart';
import 'package:dony/features/package_request/bloc/package_request_form_event.dart';
import 'package:dony/features/package_request/bloc/package_request_photos_cubit.dart';
import 'package:dony/features/package_request/data/models/package_request.dart';
import 'package:dony/features/package_request/data/models/parcel_size.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:dony/features/package_request/presentation/screens/sender/create_wizard/package_request_create_screen.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_bloc.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_event.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_state.dart';
import 'package:dony/features/profile/bloc/help_center_bloc.dart';
import 'package:dony/features/profile/data/datasources/help_center_remote_config_datasource.dart';
import 'package:dony/features/profile/data/repositories/help_center_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/currency_test_doubles.dart';
import '../../../../../../helpers/form_draft_test_doubles.dart';
import '../../../../../../helpers/l10n_test_helpers.dart';
import '../../../../../../helpers/mock_analytics_backend.dart';
import '../../../../../../helpers/mock_recent_city_store.dart';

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

/// Widget test de la publication/édition d'une demande d'envoi — le SnackBar
/// de succès a été remplacé par `DonySuccessScreen` (Task 14). Le
/// `PackageRequestFormBloc` réel (avec `PackageRequestRepository` mocké) est
/// injecté via `getIt` (comme le fait `PackageRequestCreateScreen` en
/// interne) puis piloté directement par ses events — on n'a pas besoin de
/// remplir les 3 étapes du wizard à la main pour exercer le listener de
/// succès.
class _MockRepo extends Mock implements PackageRequestRepository {}

class _MockCityRepo extends Mock implements CityRepository {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockKycBloc extends MockBloc<KycEvent, KycState> implements KycBloc {}

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockMobileMoneyAccountBloc
    extends MockBloc<MobileMoneyAccountEvent, MobileMoneyAccountState>
    implements MobileMoneyAccountBloc {}

void main() {
  late _MockRepo repo;
  late PackageRequestFormBloc capturedBloc;
  late FormDraftStore draftStore;

  final fakeRequest = PackageRequest(
    id: 'pr-created-1',
    senderId: 's-1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    desiredDate: DateTime(2026, 8, 15),
    dateToleranceDays: 3,
    weightKg: 5,
    parcelSize: ParcelSize.medium,
    transportMode: TransportMode.plane,
    categories: const ['Vêtements'],
    status: PackageRequestStatus.open,
    createdAt: DateTime(2026, 6, 10),
  );

  final fakeDraftRequest = PackageRequest(
    id: 'pr-draft-1',
    senderId: 's-1',
    departureCity: 'Paris',
    arrivalCity: 'Dakar',
    desiredDate: DateTime(2026, 8, 15),
    dateToleranceDays: 3,
    weightKg: 5,
    parcelSize: ParcelSize.medium,
    transportMode: TransportMode.plane,
    categories: const ['Vêtements'],
    status: PackageRequestStatus.draft,
    createdAt: DateTime(2026, 6, 10),
  );

  final editRequest = PackageRequest(
    id: 'pr-edit-1',
    senderId: 's-1',
    departureCity: 'Lyon',
    arrivalCity: 'Bamako',
    desiredDate: DateTime(2026, 7, 20),
    dateToleranceDays: 3,
    weightKg: 8,
    parcelSize: ParcelSize.medium,
    transportMode: TransportMode.plane,
    categories: const ['Vêtements'],
    status: PackageRequestStatus.open,
    createdAt: DateTime(2026, 5, 10),
  );

  setUpAll(() {
    registerFallbackValue(ParcelSize.small);
    registerFallbackValue(TransportMode.plane);
    registerCityFallbackValues();
  });

  setUp(() {
    // Offre PRO ouverte : le dialogue « limite atteinte » n'offre « Passer en
    // PRO » que dans ce cas (cf. pro_limit_dialog_test pour l'offre fermée).
    setProEnabled(true);
    addTearDown(() => setProEnabled(kProEnabledDefault));

    repo = _MockRepo();
    when(
      () => repo.create(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        desiredDate: any(named: 'desiredDate'),
        dateToleranceDays: any(named: 'dateToleranceDays'),
        weightKg: any(named: 'weightKg'),
        parcelSize: any(named: 'parcelSize'),
        transportMode: any(named: 'transportMode'),
        categories: any(named: 'categories'),
        negotiable: any(named: 'negotiable'),
        acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
        totalBudgetEur: any(named: 'totalBudgetEur'),
        description: any(named: 'description'),
        photoKeys: any(named: 'photoKeys'),
        pickupNeighborhood: any(named: 'pickupNeighborhood'),
        deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
        currency: any(named: 'currency'),
        parcelValue: any(named: 'parcelValue'),
        parcelValueCurrency: any(named: 'parcelValueCurrency'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
      ),
    ).thenAnswer((_) async => fakeRequest);

    // Cas saveAsDraft:true isolé de la stub générique ci-dessus (qui, faute
    // de matcher explicite sur ce paramètre nommé, ne capture que la valeur
    // par défaut `false`) — le brouillon renvoie une PackageRequest au
    // status DRAFT.
    when(
      () => repo.create(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        desiredDate: any(named: 'desiredDate'),
        dateToleranceDays: any(named: 'dateToleranceDays'),
        weightKg: any(named: 'weightKg'),
        parcelSize: any(named: 'parcelSize'),
        transportMode: any(named: 'transportMode'),
        categories: any(named: 'categories'),
        negotiable: any(named: 'negotiable'),
        acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
        totalBudgetEur: any(named: 'totalBudgetEur'),
        description: any(named: 'description'),
        photoKeys: any(named: 'photoKeys'),
        pickupNeighborhood: any(named: 'pickupNeighborhood'),
        deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
        saveAsDraft: true,
        currency: any(named: 'currency'),
        parcelValue: any(named: 'parcelValue'),
        parcelValueCurrency: any(named: 'parcelValueCurrency'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
      ),
    ).thenAnswer((_) async => fakeDraftRequest);

    when(
      () => repo.update(
        any(),
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        desiredDate: any(named: 'desiredDate'),
        dateToleranceDays: any(named: 'dateToleranceDays'),
        weightKg: any(named: 'weightKg'),
        parcelSize: any(named: 'parcelSize'),
        transportMode: any(named: 'transportMode'),
        categories: any(named: 'categories'),
        negotiable: any(named: 'negotiable'),
        acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
        totalBudgetEur: any(named: 'totalBudgetEur'),
        description: any(named: 'description'),
        photoUrl: any(named: 'photoUrl'),
        pickupNeighborhood: any(named: 'pickupNeighborhood'),
        deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
        photoKeys: any(named: 'photoKeys'),
        parcelValue: any(named: 'parcelValue'),
        parcelValueCurrency: any(named: 'parcelValueCurrency'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
      ),
    ).thenAnswer((_) async => editRequest);

    getIt.registerFactoryParam<PackageRequestFormBloc, PackageRequest?, void>((
      editing,
      _,
    ) {
      capturedBloc = PackageRequestFormBloc(
        repo,
        analytics: makeDisabledAnalytics(MockAnalyticsBackend()),
        editing: editing,
      );
      return capturedBloc;
    });
    if (getIt.isRegistered<FormDraftCubit>()) {
      getIt.unregister<FormDraftCubit>();
    }
    draftStore = registerTestFormDraftCubit();
    getIt.registerFactory<PackageRequestPhotosCubit>(
      () => PackageRequestPhotosCubit(
        repo,
        makeDisabledAnalytics(MockAnalyticsBackend()),
      ),
    );
    getIt.registerFactory<MobileMoneyAccountBloc>(() {
      final b = _MockMobileMoneyAccountBloc();
      when(() => b.state).thenReturn(const MobileMoneyAccountInitial());
      return b;
    });
    getIt.registerFactory<CitySearchBloc>(
      () => CitySearchBloc(_MockCityRepo()),
    );
    registerFakeRecentCityStore();
  });

  tearDown(() {
    if (getIt.isRegistered<PackageRequestFormBloc>()) {
      getIt.unregister<PackageRequestFormBloc>();
    }
    if (getIt.isRegistered<PackageRequestPhotosCubit>()) {
      getIt.unregister<PackageRequestPhotosCubit>();
    }
    if (getIt.isRegistered<MobileMoneyAccountBloc>()) {
      getIt.unregister<MobileMoneyAccountBloc>();
    }
    if (getIt.isRegistered<CitySearchBloc>()) {
      getIt.unregister<CitySearchBloc>();
    }
    unregisterFakeRecentCityStore();
  });

  /// [wizardAlone] : l'assistant est la SEULE page de la pile, comme en prod
  /// quand l'intro de publication, atteinte par un `go` (premiers pas de
  /// l'accueil), le remplace par `pushReplacement`.
  Widget buildHarness({
    String helpConfigJson = _emptyHelpConfigJson,
    bool wizardAlone = false,
    PackageRequest? wizardExtra,
    String? kycStatus,
    Map<String, dynamic>? resumeData,
  }) {
    final router = GoRouter(
      initialLocation: wizardAlone ? '/wizard' : '/',
      initialExtra: wizardAlone ? wizardExtra : null,
      routes: [
        GoRoute(
          path: '/',
          builder: (ctx, state) => Scaffold(
            body: Builder(
              builder: (inner) => Column(
                children: [
                  ElevatedButton(
                    key: const Key('open-create'),
                    onPressed: () => inner.push<void>('/wizard'),
                    child: const Text('Créer'),
                  ),
                  ElevatedButton(
                    key: const Key('open-edit'),
                    onPressed: () =>
                        inner.push<void>('/wizard', extra: editRequest),
                    child: const Text('Éditer'),
                  ),
                ],
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/wizard',
          builder: (_, state) => BlocProvider<HelpCenterBloc>(
            create: (_) => HelpCenterBloc(
              HelpCenterRepository(
                _StaticHelpCenterSource(helpConfigJson),
                fallbackJsonLoader: () async => _emptyHelpConfigJson,
              ),
              makeDisabledAnalytics(MockAnalyticsBackend()),
            )..add(const HelpCenterLoadRequested()),
            child: PackageRequestCreateScreen(
              initial: state.extra as PackageRequest?,
              resuming: resumeData == null
                  ? null
                  : PackageRequestDraftResume(resumeData),
            ),
          ),
        ),
        GoRoute(
          path: '/package-requests/:id',
          builder: (_, state) =>
              Scaffold(body: Text('Détail ${state.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/package-requests/:id/affiche',
          builder: (_, state) => Scaffold(
            body: Text(
              'Affiche ${state.pathParameters['id']} '
              '${(state.extra as PackageRequest?)?.id}',
            ),
          ),
        ),
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('Accueil')),
        ),
        GoRoute(
          path: '/profile/help/tutorial/:tutorialId',
          builder: (_, state) => Scaffold(
            body: Text('TutorialStub:${state.pathParameters['tutorialId']}'),
          ),
        ),
        GoRoute(
          path: '/profile/upgrade-to-pro',
          builder: (_, _) => const Scaffold(body: Text('UpgradeToProStub')),
        ),
      ],
    );
    final app = MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.light(),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('fr', 'FR'), Locale('en')],
    );
    if (kycStatus == null) return app;
    // Compte connecté : la vérification d'identité au clic sur « Publier »
    // lit son statut.
    final authBloc = _MockAuthBloc();
    whenListen(
      authBloc,
      const Stream<AuthState>.empty(),
      initialState: AuthAuthenticated(
        UserModel(
          id: 'sender-1',
          roles: const ['SENDER'],
          kycStatus: kycStatus,
          status: 'ACTIVE',
        ),
      ),
    );
    final kycBloc = _MockKycBloc();
    whenListen(
      kycBloc,
      const Stream<KycState>.empty(),
      initialState: const KycInitial(),
    );
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>.value(value: authBloc),
        BlocProvider<KycBloc>.value(value: kycBloc),
      ],
      child: app,
    );
  }

  Future<void> driveToSuccess(
    WidgetTester tester, {
    bool editing = false,
    bool saveAsDraft = false,
    bool wizardAlone = false,
    String helpConfigJson = _emptyHelpConfigJson,
  }) async {
    await tester.pumpWidget(
      buildHarness(
        helpConfigJson: helpConfigJson,
        wizardAlone: wizardAlone,
        wizardExtra: editing ? editRequest : null,
      ),
    );
    if (!wizardAlone) {
      await tester.tap(find.byKey(Key(editing ? 'open-edit' : 'open-create')));
    }
    await tester.pumpAndSettle();

    capturedBloc
      ..add(
        FormStep1Submitted(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          desiredDate: DateTime(2026, 8, 15),
          dateToleranceDays: 3,
          transportMode: TransportMode.plane,
        ),
      )
      ..add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.medium,
          categories: ['Vêtements'],
          parcelValue: 120,
          parcelValueCurrency: SupportedCurrency.eur,
          customsRiskAcknowledged: false,
        ),
      )
      ..add(FormStep3Submitted(targetPriceEur: 25, saveAsDraft: saveAsDraft));
    await tester.pumpAndSettle();
  }

  /// Pousse le wizard jusqu'à l'étape 3 (budget) sans la soumettre — utile
  /// pour piloter le CTA « Aperçu » et la sheet qu'il ouvre depuis l'UI
  /// réelle, plutôt que de dispatcher `FormStep3Submitted` directement.
  Future<void> driveToStep3(
    WidgetTester tester, {
    String? kycStatus,
    Map<String, dynamic>? resumeData,
  }) async {
    await tester.pumpWidget(
      buildHarness(kycStatus: kycStatus, resumeData: resumeData),
    );
    await tester.tap(find.byKey(const Key('open-create')));
    await tester.pumpAndSettle();

    capturedBloc
      ..add(
        FormStep1Submitted(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          desiredDate: DateTime(2026, 8, 15),
          dateToleranceDays: 3,
          transportMode: TransportMode.plane,
        ),
      )
      ..add(
        const FormStep2Submitted(
          weightKg: 5,
          parcelSize: ParcelSize.medium,
          categories: ['Vêtements'],
          parcelValue: 120,
          parcelValueCurrency: SupportedCurrency.eur,
          customsRiskAcknowledged: false,
        ),
      )
      ..add(const PackageRequestTotalBudgetChanged(25));
    await tester.pumpAndSettle();
  }

  /// Matcher `repo.create` complet, à combiner avec `.thenAnswer`/`.thenThrow`
  /// (stub) ou `.called(1)` (verify) — évite de dupliquer les 15 paramètres
  /// nommés à chaque nouveau cas `saveAsDraft`.
  Future<PackageRequest> Function() createCall({required bool saveAsDraft}) =>
      () => repo.create(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        desiredDate: any(named: 'desiredDate'),
        dateToleranceDays: any(named: 'dateToleranceDays'),
        weightKg: any(named: 'weightKg'),
        parcelSize: any(named: 'parcelSize'),
        transportMode: any(named: 'transportMode'),
        categories: any(named: 'categories'),
        negotiable: any(named: 'negotiable'),
        acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
        totalBudgetEur: any(named: 'totalBudgetEur'),
        description: any(named: 'description'),
        photoKeys: any(named: 'photoKeys'),
        pickupNeighborhood: any(named: 'pickupNeighborhood'),
        deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
        saveAsDraft: saveAsDraft,
        currency: any(named: 'currency'),
        parcelValue: any(named: 'parcelValue'),
        parcelValueCurrency: any(named: 'parcelValueCurrency'),
        customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
      );

  List<dynamic> captureSaveAsDraftCalls() => verify(
    () => repo.create(
      departureCity: any(named: 'departureCity'),
      arrivalCity: any(named: 'arrivalCity'),
      desiredDate: any(named: 'desiredDate'),
      dateToleranceDays: any(named: 'dateToleranceDays'),
      weightKg: any(named: 'weightKg'),
      parcelSize: any(named: 'parcelSize'),
      transportMode: any(named: 'transportMode'),
      categories: any(named: 'categories'),
      negotiable: any(named: 'negotiable'),
      acceptedPaymentMethods: any(named: 'acceptedPaymentMethods'),
      totalBudgetEur: any(named: 'totalBudgetEur'),
      description: any(named: 'description'),
      photoKeys: any(named: 'photoKeys'),
      pickupNeighborhood: any(named: 'pickupNeighborhood'),
      deliveryNeighborhood: any(named: 'deliveryNeighborhood'),
      currency: any(named: 'currency'),
      saveAsDraft: captureAny(named: 'saveAsDraft'),
      parcelValue: any(named: 'parcelValue'),
      parcelValueCurrency: any(named: 'parcelValueCurrency'),
      customsRiskAcknowledged: any(named: 'customsRiskAcknowledged'),
    ),
  ).captured;

  testWidgets('étape 1 en création : plus de bandeau devise', (tester) async {
    registerCurrencyPreference(42);
    await tester.pumpWidget(buildHarness());
    await tester.tap(find.byKey(const Key('open-create')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('currency-publish-banner')), findsNothing);
    expect(find.text('Devise à confirmer'), findsNothing);
    expect(find.byKey(const Key('step1-departure-city')), findsOneWidget);
  });

  testWidgets('étape 1 en édition : pas de bandeau devise', (tester) async {
    await tester.pumpWidget(buildHarness());
    await tester.tap(find.byKey(const Key('open-edit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('currency-publish-banner')), findsNothing);
  });

  testWidgets('publication réussie : le brouillon local est effacé', (
    tester,
  ) async {
    await draftStore.save(FormDraftKind.packageRequest, {'step': 1});

    await driveToSuccess(tester);

    expect(await draftStore.read(FormDraftKind.packageRequest), isNull);
  });

  testWidgets('création réussie affiche DonySuccessScreen (plus de SnackBar)', (
    tester,
  ) async {
    await driveToSuccess(tester);

    expect(find.byType(SnackBar), findsNothing);
    expect(
      find.text('Demande publiée — les voyageurs sont notifiés'),
      findsNothing,
    );

    expect(find.byType(DonySuccessScreen), findsOneWidget);
    final successScreen = tester.widget<DonySuccessScreen>(
      find.byType(DonySuccessScreen),
    );
    // Repris par la fenêtre de la roue ouverte sur cet écran.
    expect(successScreen.momentShare, isNotNull);
    expect(successScreen.mascotteType, DonyMascotteType.succes);
    expect(find.text('Demande publiée !'), findsOneWidget);
    expect(
      find.text(
        'Les voyageurs sont notifiés. Vous recevrez des offres très vite.',
      ),
      findsOneWidget,
    );
    expect(find.text('Voir ma demande'), findsOneWidget);
  });

  testWidgets(
    'édition réussie affiche DonySuccessScreen avec le libellé édition',
    (tester) async {
      await driveToSuccess(tester, editing: true);

      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('Demande modifiée'), findsNothing);

      expect(find.byType(DonySuccessScreen), findsOneWidget);
      expect(find.text('Demande modifiée !'), findsOneWidget);
      expect(find.text('Vos modifications sont en ligne.'), findsOneWidget);
      expect(find.text('Voir ma demande'), findsOneWidget);
    },
  );

  testWidgets(
    'CTA « Voir ma demande » ferme le wizard et navigue vers le détail',
    (tester) async {
      await driveToSuccess(tester);
      expect(find.byType(DonySuccessScreen), findsOneWidget);

      await tester.tap(find.text('Voir ma demande'));
      await tester.pumpAndSettle();

      expect(find.byType(DonySuccessScreen), findsNothing);
      expect(find.byType(PackageRequestCreateScreen), findsNothing);
      expect(find.text('Détail pr-created-1'), findsOneWidget);
    },
  );

  testWidgets(
    'création : « Partager mon affiche » ferme le wizard et ouvre l\'affiche',
    (tester) async {
      await driveToSuccess(tester);
      expect(find.text('Partager mon affiche'), findsOneWidget);

      await tester.tap(find.text('Partager mon affiche'));
      await tester.pumpAndSettle();

      expect(find.byType(DonySuccessScreen), findsNothing);
      expect(find.byType(PackageRequestCreateScreen), findsNothing);
      // La demande créée voyage en extra : l'affiche s'ouvre sans attendre.
      expect(find.text('Affiche pr-created-1 pr-created-1'), findsOneWidget);
    },
  );

  // YADONY-FLUTTER-PROD-2Y et 2Z (06/11/2026, 1.0.2+1041, Android) : les deux
  // boutons de l'écran de succès faisaient `context.pop()` sur un assistant
  // seul dans la pile, d'où « GoError: There is nothing to pop », fatal.
  // L'état garde `success` tant que l'assistant vit : sans filtre, chaque état
  // émis après la publication empilait un écran de succès de plus. Le second
  // masquait aussi le crash ci-dessous dans les tests (le pop le fermait).
  testWidgets('un seul écran de succès, même si l\'état change ensuite', (
    tester,
  ) async {
    await driveToSuccess(tester);

    capturedBloc.add(const PackageRequestTotalBudgetChanged(30));
    await tester.pumpAndSettle();

    expect(find.byType(DonySuccessScreen, skipOffstage: false), findsOneWidget);
  });

  group('assistant seul dans la pile', () {
    testWidgets('« Voir ma demande » ouvre le détail sans planter', (
      tester,
    ) async {
      await driveToSuccess(tester, wizardAlone: true);
      expect(find.byType(DonySuccessScreen), findsOneWidget);

      await tester.tap(find.text('Voir ma demande'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(DonySuccessScreen), findsNothing);
      expect(find.byType(PackageRequestCreateScreen), findsNothing);
      expect(find.text('Détail pr-created-1'), findsOneWidget);
    });

    testWidgets('« Partager mon affiche » ouvre l\'affiche sans planter', (
      tester,
    ) async {
      await driveToSuccess(tester, wizardAlone: true);

      await tester.tap(find.text('Partager mon affiche'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(PackageRequestCreateScreen), findsNothing);
      expect(find.text('Affiche pr-created-1 pr-created-1'), findsOneWidget);
    });

    testWidgets('édition : « Voir ma demande » ouvre le détail sans planter', (
      tester,
    ) async {
      await driveToSuccess(tester, editing: true, wizardAlone: true);

      await tester.tap(find.text('Voir ma demande'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(PackageRequestCreateScreen), findsNothing);
      expect(find.text('Détail pr-edit-1'), findsOneWidget);
    });
  });

  testWidgets('édition : pas de « Partager mon affiche »', (tester) async {
    await driveToSuccess(tester, editing: true);

    expect(find.byType(DonySuccessScreen), findsOneWidget);
    expect(find.text('Partager mon affiche'), findsNothing);
  });

  testWidgets(
    'édition : CTA « Voir ma demande » ferme le wizard SANS repousser un '
    'second écran détail (régression : le retour au caller par pop(true) '
    'doublonnait avec un router.push vers la même demande)',
    (tester) async {
      await driveToSuccess(tester, editing: true);
      expect(find.byType(DonySuccessScreen), findsOneWidget);

      await tester.tap(find.text('Voir ma demande'));
      await tester.pumpAndSettle();

      expect(find.byType(DonySuccessScreen), findsNothing);
      expect(find.byType(PackageRequestCreateScreen), findsNothing);
      // pop(true) suffit : on retrouve l'appelant (ici le launcher du
      // harness), jamais une route détail poussée par-dessus.
      expect(find.text('Détail pr-edit-1'), findsNothing);
      expect(find.byKey(const Key('open-edit')), findsOneWidget);
    },
  );

  testWidgets('bouton fermer (X) par défaut ramène vers /home', (tester) async {
    await driveToSuccess(tester);
    expect(find.byType(DonySuccessScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();

    expect(find.byType(DonySuccessScreen), findsNothing);
    expect(find.byType(PackageRequestCreateScreen), findsNothing);
    expect(find.text('Accueil'), findsOneWidget);
  });

  testWidgets(
    'échec serveur : la vraie erreur est affichée, jamais « Erreur réseau » '
    '(régression : le listener passait un texte au présenteur, qui le '
    'reclassait en erreur réseau quel que soit le statut HTTP)',
    (tester) async {
      when(createCall(saveAsDraft: false)).thenThrow(
        const ValidationException(
          'Validation failed',
          errors: {
            'totalBudgetEur': ['Le budget dépasse le plafond de la devise.'],
          },
        ),
      );

      await driveToSuccess(tester);

      expect(find.byType(DonySuccessScreen), findsNothing);
      expect(find.text('Erreur réseau'), findsNothing);
      expect(find.text('Données invalides'), findsOneWidget);
      expect(
        find.text('Le budget dépasse le plafond de la devise.'),
        findsOneWidget,
      );
    },
  );

  // ── Task 3 : sheet d'aperçu + option brouillon ──────────────────────────

  testWidgets(
    'succès en brouillon affiche le titre, le CTA et l\'analyticsContext '
    'dédiés (variante DonySuccessScreen)',
    (tester) async {
      await driveToSuccess(tester, saveAsDraft: true);

      expect(find.byType(DonySuccessScreen), findsOneWidget);
      final successScreen = tester.widget<DonySuccessScreen>(
        find.byType(DonySuccessScreen),
      );
      expect(find.text('Brouillon enregistré !'), findsOneWidget);
      expect(
        find.text('Vous pourrez la publier quand vous le souhaitez.'),
        findsOneWidget,
      );
      expect(find.text('Voir mon brouillon'), findsOneWidget);
      expect(successScreen.analyticsContext, 'package_request_draft_saved');
    },
  );

  testWidgets(
    'CTA « Aperçu » à l\'étape finale ouvre PackageRequestPreviewSheet',
    (tester) async {
      await driveToStep3(tester);

      expect(find.text('Aperçu'), findsOneWidget);
      await tester.tap(find.text('Aperçu'));
      await tester.pumpAndSettle();

      expect(find.text('Aperçu de votre demande'), findsOneWidget);
      expect(find.byKey(const Key('preview-publish')), findsOneWidget);
      expect(find.byKey(const Key('preview-save-draft')), findsOneWidget);
    },
  );

  testWidgets(
    'aperçu : devise du formulaire (XOF), jamais la devise active (USD) — '
    'FLUTTER-HB',
    (tester) async {
      registerCurrencyPreference('USD');
      await driveToStep3(tester);

      capturedBloc
        ..add(const PackageRequestCurrencyChanged(SupportedCurrency.xof))
        // Passer en CFA coche le mobile money ; sans compte actif, la CTA
        // resterait désactivée.
        ..add(
          const PackageRequestPaymentMethodToggled(PaymentMethod.mobileMoney),
        )
        ..add(const PackageRequestTotalBudgetChanged(6500));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Aperçu'));
      await tester.pumpAndSettle();

      expect(find.text('Aperçu de votre demande'), findsOneWidget);
      final expected = CurrencyFormatter.formatOrPlain(
        6500,
        SupportedCurrency.xof,
      );
      expect(expected, contains('F CFA'));
      expect(
        find.textContaining('Budget indicatif : $expected'),
        findsOneWidget,
      );
      expect(find.textContaining(r'$'), findsNothing);
    },
  );

  testWidgets(
    'confirmer l\'aperçu publie la demande normalement (saveAsDraft: false)',
    (tester) async {
      await driveToStep3(tester);

      await tester.tap(find.text('Aperçu'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('preview-publish')));
      await tester.pumpAndSettle();

      expect(captureSaveAsDraftCalls(), [false]);
      verifyNever(createCall(saveAsDraft: true));

      expect(find.byType(DonySuccessScreen), findsOneWidget);
      expect(find.text('Demande publiée !'), findsOneWidget);
    },
  );

  group('identité non vérifiée au clic sur « Publier »', () {
    late _MockAnalyticsService analytics;

    setUp(() {
      analytics = _MockAnalyticsService();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      getIt.registerSingleton<AnalyticsService>(analytics);
    });

    tearDown(() => getIt.unregister<AnalyticsService>());

    Future<void> publish(WidgetTester tester) async {
      await tester.tap(find.text('Aperçu'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('preview-publish')));
      await tester.pumpAndSettle();
    }

    testWidgets('saisie gardée en brouillon (kyc_gate) puis feuille '
        '« Dernière étape », rien n\'est publié', (tester) async {
      await driveToStep3(tester, kycStatus: 'NOT_STARTED');
      await publish(tester);

      verifyNever(createCall(saveAsDraft: false));
      final stored = await draftStore.read(FormDraftKind.packageRequest);
      expect(stored, isNotNull);
      expect(FormDraftCubit.isFromKycGate(stored!.data), isTrue);
      expect(stored.data['departureCity'], 'Paris');
      expect(stored.step, 2);
      expect(
        find.text('Dernière étape : vérifiez votre identité'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Votre demande est enregistrée. Vérifiez votre identité (environ 2 '
          'minutes) puis publiez-la. Les voyageurs voient que vous êtes '
          'vérifié : c\'est ce qui les met en confiance.',
        ),
        findsOneWidget,
      );
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.publishKycGateShown,
          properties: {'role': 'sender', 'kyc_status': 'not_started'},
        ),
      ).called(1);
    });

    testWidgets('vérification en cours : la demande attend en brouillon', (
      tester,
    ) async {
      await driveToStep3(tester, kycStatus: 'PENDING');
      await publish(tester);
      verifyNever(createCall(saveAsDraft: false));
      expect(find.text('Vérification en cours'), findsOneWidget);
      expect(
        find.textContaining('Votre demande est enregistrée : elle vous attend'),
        findsOneWidget,
      );
    });

    testWidgets('brouillon serveur toujours permis sans identité vérifiée', (
      tester,
    ) async {
      await driveToStep3(tester, kycStatus: 'NOT_STARTED');
      await tester.tap(find.text('Aperçu'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('preview-save-draft')));
      await tester.pumpAndSettle();
      expect(captureSaveAsDraftCalls(), [true]);
      expect(
        find.text('Dernière étape : vérifiez votre identité'),
        findsNothing,
      );
    });

    testWidgets('identité vérifiée : publication directe, aucune feuille', (
      tester,
    ) async {
      await driveToStep3(tester, kycStatus: 'VERIFIED');
      await publish(tester);
      expect(captureSaveAsDraftCalls(), [false]);
      expect(find.text('Demande publiée !'), findsOneWidget);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.publishKycGateResumed,
          properties: any(named: 'properties'),
        ),
      );
    });

    testWidgets('retour vérifié (brouillon kyc_gate repris) : publication '
        'puis publish_kyc_gate_resumed', (tester) async {
      await driveToStep3(
        tester,
        kycStatus: 'VERIFIED',
        resumeData: const {'step': 0, 'kycGate': true},
      );
      await publish(tester);
      expect(captureSaveAsDraftCalls(), [false]);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.publishKycGateResumed,
          properties: {'role': 'sender'},
        ),
      ).called(1);
    });
  });

  testWidgets('enregistrer en brouillon depuis l\'aperçu (saveAsDraft: true)', (
    tester,
  ) async {
    await driveToStep3(tester);

    await tester.tap(find.text('Aperçu'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('preview-save-draft')));
    await tester.pumpAndSettle();

    expect(captureSaveAsDraftCalls(), [true]);
    verifyNever(createCall(saveAsDraft: false));

    expect(find.byType(DonySuccessScreen), findsOneWidget);
    expect(find.text('Brouillon enregistré !'), findsOneWidget);
    // Un brouillon n'est pas public : rien à diffuser.
    expect(find.text('Partager mon affiche'), findsNothing);
  });

  testWidgets('limite de brouillons atteinte affiche le dialogue et propose de '
      'passer en PRO', (tester) async {
    // Écrase le stub saveAsDraft:true du setUp (qui répond fakeDraftRequest)
    // pour ce test seulement — même instance de repo, dernier stub gagne.
    when(createCall(saveAsDraft: true)).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/package-requests'),
        error: const ForbiddenException(
          'Limite de 1 brouillon(s) atteinte.',
          'draft-limit-reached',
        ),
      ),
    );

    await driveToStep3(tester);

    await tester.tap(find.text('Aperçu'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('preview-save-draft')));
    await tester.pumpAndSettle();

    expect(find.text('Limite de brouillons atteinte'), findsOneWidget);
    // Relecture finale du lot K, constat 1 : le detail brut du serveur
    // n'est plus affiché, seulement le texte traduit du catalogue (le
    // chiffre de la limite disparaît, cf. errorDraftLimitReachedMessage).
    expect(
      find.text('Passez en PRO pour créer davantage de brouillons.'),
      findsOneWidget,
    );
    expect(find.text('Limite de 1 brouillon(s) atteinte.'), findsNothing);
    expect(find.byType(DonySuccessScreen), findsNothing);

    await tester.tap(find.text('Passer en PRO'));
    await tester.pumpAndSettle();

    expect(find.text('UpgradeToProStub'), findsOneWidget);
  });

  testWidgets(
    'limite de brouillons atteinte, anglais : texte du catalogue, jamais le detail serveur',
    (tester) async {
      useEnglish();
      when(createCall(saveAsDraft: true)).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/package-requests'),
          error: const ForbiddenException(
            'Limite de 1 brouillon(s) atteinte.',
            'draft-limit-reached',
          ),
        ),
      );

      await driveToStep3(tester);

      await tester.tap(find.text('Preview'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('preview-save-draft')));
      await tester.pumpAndSettle();

      expect(find.text('Draft limit reached'), findsOneWidget);
      expect(
        find.text('Upgrade to Pro to create more drafts.'),
        findsOneWidget,
      );
      expect(find.text('Limite de 1 brouillon(s) atteinte.'), findsNothing);
    },
  );

  testWidgets('titre de l\'étape 1 traduit en anglais (création)', (
    tester,
  ) async {
    useEnglish();
    await tester.pumpWidget(buildHarness());
    await tester.tap(find.byKey(const Key('open-create')));
    await tester.pumpAndSettle();

    expect(find.text('The trip'), findsOneWidget);
    expect(find.text('Le trajet'), findsNothing);
  });

  testWidgets('titre de l\'étape 1 traduit en anglais (édition)', (
    tester,
  ) async {
    useEnglish();
    await tester.pumpWidget(buildHarness());
    await tester.tap(find.byKey(const Key('open-edit')));
    await tester.pumpAndSettle();

    expect(find.text('Edit the request'), findsOneWidget);
  });

  testWidgets('titre de l\'étape 3 (budget) traduit en anglais', (
    tester,
  ) async {
    useEnglish();
    await driveToStep3(tester);

    expect(find.text('The price'), findsOneWidget);
  });
}
