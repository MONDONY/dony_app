import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/models/connect_account_status.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/form_draft_cubit.dart';
import 'package:dony/core/storage/form_draft_store.dart';
import 'package:dony/features/ai_form_draft/data/ai_form_draft_models.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/bloc/city_search_event.dart';
import 'package:dony/features/city/bloc/city_search_state.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/kyc/presentation/kyc_return_route.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_series_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_suggestions_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_content_catalog_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_import.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_publish.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/models/trip_form_draft.dart';
import 'package:dony/features/matching/data/models/trip_price_suggestion.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/data/repositories/price_suggestion_repository.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_screen.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/create_trip_wizard_screen.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/trip_wizard_publisher.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_bloc.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_state.dart';
import 'package:dony/features/pickup_addresses/data/repositories/pickup_address_repository.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:dony/features/publish_gate/bloc/publish_kyc_gate_cubit.dart';
import 'package:dony/features/shopping/bloc/shopping_option_draft_cubit.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/trip_templates/data/models/trip_template.dart';
import 'package:dony/features/trip_templates/data/repositories/trip_template_repository.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_corridor.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../features/matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;
import '../../../../../features/video_modal/moment_test_support.dart';
import '../../../../../helpers/ai_form_draft_test_doubles.dart';
import '../../../../../helpers/form_draft_test_doubles.dart';
import '../../../../../helpers/mock_recent_city_store.dart';
import '../../../../../helpers/shopping_option_test_helpers.dart'
    show readyShoppingOption, registerShoppingOptionFakes;
import '../../../../../helpers/stripe_account_test_doubles.dart';
import 'summary_harness.dart'
    show
        MockAnnouncementBloc,
        MockMobileMoneyAccountBloc,
        SummaryHarness,
        completeWizardData,
        kDelivery,
        kPickup;

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockCitySearchBloc extends MockBloc<CitySearchEvent, CitySearchState>
    implements CitySearchBloc {}

class _MockAddressService extends Mock implements AddressAutocompleteService {}

class _MockPickups extends Mock implements PickupAddressRepository {}

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

class _MockStoresRepository extends Mock implements CompanyStoresRepository {}

class _MockPriceSuggestions extends Mock implements PriceSuggestionRepository {}

class _MockPriceGrid extends Mock implements PriceGridRepository {}

class _MockContentCategories extends Mock
    implements IContentCategoryRepository {}

class _MockTemplates extends Mock implements TripTemplateRepository {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

void main() {
  late _MockAnalytics analytics;

  setUpAll(() async {
    registerCityFallbackValues();
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  setUp(() {
    // L'écran 1 pose deux champs de ville : suggestions et récents factices.
    registerFakeRecentCityStore();
    if (getIt.isRegistered<CitySearchBloc>()) {
      getIt.unregister<CitySearchBloc>();
    }
    getIt.registerFactory<CitySearchBloc>(() {
      final b = _MockCitySearchBloc();
      whenListen(
        b,
        const Stream<CitySearchState>.empty(),
        initialState: const CitySearchInitial(),
      );
      return b;
    });
    // L'écran 3 pose une recherche d'adresse, qui lit le service dans GetIt.
    if (getIt.isRegistered<AddressAutocompleteService>()) {
      getIt.unregister<AddressAutocompleteService>();
    }
    getIt.registerSingleton<AddressAutocompleteService>(_MockAddressService());
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    if (getIt.isRegistered<TripWizardCubit>()) {
      getIt.unregister<TripWizardCubit>();
    }
    if (getIt.isRegistered<TripRecurrenceCubit>()) {
      getIt.unregister<TripRecurrenceCubit>();
    }
    getIt.registerFactory<TripRecurrenceCubit>(
      () => TripRecurrenceCubit(analytics),
    );
    getIt.registerFactoryParam<
      TripWizardCubit,
      ({bool isCompany, bool isGpPro}),
      void
    >(
      (p, _) => TripWizardCubit(
        analytics,
        isCompany: p.isCompany,
        isGpPro: p.isGpPro,
        now: () => DateTime(2026, 12, 11, 10),
      ),
    );
  });

  tearDown(() {
    if (getIt.isRegistered<AddressAutocompleteService>()) {
      getIt.unregister<AddressAutocompleteService>();
    }
    unregisterFakeRecentCityStore();
    if (getIt.isRegistered<CitySearchBloc>()) {
      getIt.unregister<CitySearchBloc>();
    }
    if (getIt.isRegistered<TripWizardCubit>()) {
      getIt.unregister<TripWizardCubit>();
    }
    if (getIt.isRegistered<TripRecurrenceCubit>()) {
      getIt.unregister<TripRecurrenceCubit>();
    }
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    AuthBloc? authBloc,
    Locale locale = AppL10n.fr,
    CreateTripArgs? args,
  }) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/wizard',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('home-page')),
        ),
        GoRoute(
          path: '/wizard',
          builder: (_, _) => CreateTripWizardScreen(args: args),
        ),
      ],
    );
    Widget app = MaterialApp.router(
      theme: AppTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    );
    if (authBloc != null) {
      app = BlocProvider<AuthBloc>.value(value: authBloc, child: app);
    }
    await tester.pumpWidget(app);
    await tester.pump();
  }

  /// Laisse le temps aux animations (barre de progression) et au flux du cubit.
  Future<void> settle(WidgetTester tester) =>
      tester.pump(const Duration(milliseconds: 400));

  TripWizardCubit cubitOf(WidgetTester tester) =>
      tester.element(find.byType(StepWizardScaffold)).read<TripWizardCubit>();

  testWidgets('opens on step 1 with progress 1 of 9', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpScreen(tester);

    expect(find.text('Publier un trajet'), findsOneWidget);
    expect(find.text('Où allez-vous ?'), findsOneWidget);
    expect(find.bySemanticsLabel('Étape 1 sur 9'), findsOneWidget);
    expect(find.text('Précédent'), findsNothing);
    expect(find.text('Suivant'), findsOneWidget);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.tripCreateStarted,
        properties: {'flow': 'wizard'},
      ),
    ).called(1);
    verify(
      () => analytics.logEvent(
        AnalyticsEvents.tripCreateStepViewed,
        properties: {
          'step': 1,
          'company': false,
          'gp_pro': false,
          'flow': 'wizard',
        },
      ),
    ).called(1);
    handle.dispose();
  });

  testWidgets('company and gp pro flags come from the signed-in user', (
    tester,
  ) async {
    final auth = _MockAuthBloc();
    const user = UserModel(
      id: 'u1',
      roles: ['TRAVELER'],
      kycStatus: 'VERIFIED',
      status: 'ACTIVE',
      gpPro: true,
      businessName: 'Sahel Express',
      businessCountry: 'FR',
    );
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: const AuthAuthenticated(user),
    );
    await pumpScreen(tester, authBloc: auth);

    verify(
      () => analytics.logEvent(
        AnalyticsEvents.tripCreateStepViewed,
        properties: {
          'step': 1,
          'company': true,
          'gp_pro': true,
          'flow': 'wizard',
        },
      ),
    ).called(1);
  });

  testWidgets('places screen gets suggestions and the company stores', (
    tester,
  ) async {
    final pickups = _MockPickups();
    final announcements = _MockAnnouncements();
    final storesRepository = _MockStoresRepository();
    when(() => pickups.getAll()).thenAnswer((_) async => const []);
    when(() => announcements.getMyAnnouncements()).thenAnswer(
      (_) async => (announcements: <AnnouncementModel>[], totalElements: 0),
    );
    when(() => storesRepository.listStores()).thenAnswer(
      (_) async => [
        const StoreModel(
          id: 'm1',
          name: 'Boutique Paris 18',
          addressLabel: '1 rue Ordener, Paris',
          city: 'Paris',
          lat: 48.89,
          lng: 2.35,
        ),
      ],
    );
    getIt.registerFactory<TripAddressSuggestionsCubit>(
      () => TripAddressSuggestionsCubit(pickups, announcements, analytics),
    );
    getIt.registerFactory<TripStoresCubit>(
      () => TripStoresCubit(storesRepository, analytics),
    );
    addTearDown(() {
      getIt.unregister<TripAddressSuggestionsCubit>();
      getIt.unregister<TripStoresCubit>();
    });
    final auth = _MockAuthBloc();
    const user = UserModel(
      id: 'u1',
      roles: ['TRAVELER'],
      kycStatus: 'VERIFIED',
      status: 'ACTIVE',
      gpPro: true,
      businessName: 'Sahel Express',
      businessCountry: 'FR',
    );
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: const AuthAuthenticated(user),
    );
    await pumpScreen(tester, authBloc: auth);
    final cubit = cubitOf(tester);
    cubit.update(
      (d) => d.copyWith(departureCity: 'Paris', arrivalCity: 'Dakar'),
    );
    cubit.goTo(TripWizardStep.pickup);
    await settle(tester);
    await settle(tester);
    await settle(tester);

    expect(find.text('Boutique Paris 18'), findsOneWidget);
    expect(find.text('Vos magasins'), findsOneWidget);
    expect(cubit.state.data.pickup, isNotNull);
    // Le retrait à Dakar attend son écran.
    expect(cubit.state.data.delivery, isNull);
  });

  testWidgets('the two address screens do not share their state', (
    tester,
  ) async {
    await pumpScreen(tester);
    final cubit = cubitOf(tester);
    cubit.update(
      (d) => d.copyWith(departureCity: 'Paris', arrivalCity: 'Dakar'),
    );
    cubit.goTo(TripWizardStep.pickup);
    await settle(tester);
    expect(find.text('Où vous remet-on les colis ?'), findsOneWidget);
    expect(find.text('À Paris, le jour du départ.'), findsOneWidget);
    expect(find.byKey(const Key('places-pickup-search')), findsOneWidget);
    expect(find.byKey(const Key('places-notes')), findsNothing);

    cubit.goTo(TripWizardStep.delivery);
    await settle(tester);
    expect(find.text('Où récupère-t-on les colis ?'), findsOneWidget);
    expect(find.text('À Dakar, à votre arrivée.'), findsOneWidget);
    expect(find.byKey(const Key('places-pickup-search')), findsNothing);
    expect(find.byKey(const Key('places-delivery-search')), findsOneWidget);
    expect(find.byKey(const Key('places-notes')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a store side locked by the server survives a city change', (
    tester,
  ) async {
    final storesRepository = _MockStoresRepository();
    when(() => storesRepository.listStores()).thenAnswer((_) async => const []);
    getIt.registerFactory<TripStoresCubit>(
      () => TripStoresCubit(storesRepository, analytics),
    );
    addTearDown(() => getIt.unregister<TripStoresCubit>());
    await pumpScreen(tester);
    final cubit = cubitOf(tester);
    const store = StoreModel(
      id: 'm1',
      name: 'Boutique Paris 18',
      addressLabel: '1 rue Ordener, Paris',
      city: 'Paris',
      lat: 48.89,
      lng: 2.35,
    );
    cubit.update(
      (d) => d.copyWith(
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
        pickup: StoreAddressData(store),
      ),
    );

    // Le serveur fige le magasin de départ (409), puis la ville change.
    tester
        .element(find.byType(StepWizardScaffold))
        .read<TripStoresCubit>()
        .lockFromError(
          const NetworkException('verrou', code: 'departure-store-locked'),
        );
    await settle(tester);
    cubit.update((d) => d.copyWith(departureCity: 'Lyon'));

    expect(cubit.state.data.pickup, isA<StoreAddressData>());
  });

  testWidgets('works in English', (tester) async {
    await pumpScreen(tester, locale: AppL10n.en);
    expect(find.text('Post a trip'), findsOneWidget);
    expect(find.text('Where are you going?'), findsOneWidget);
  });

  testWidgets('next on an incomplete screen shows the missing hint', (
    tester,
  ) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Suivant'));
    await settle(tester);

    expect(find.text('Complétez ce qui est en orange'), findsOneWidget);
    expect(find.text('Où allez-vous ?'), findsOneWidget);
  });

  testWidgets('next moves on, subtitle shows route and date, back returns', (
    tester,
  ) async {
    await pumpScreen(tester);
    cubitOf(tester).update(
      (d) => d.copyWith(
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
        departureDate: DateTime(2026, 12, 19),
      ),
    );
    await settle(tester);
    expect(find.text('Paris → Dakar · sam. 19 déc.'), findsOneWidget);

    await tester.tap(find.text('Suivant'));
    await settle(tester);
    expect(find.text('Quand partez-vous ?'), findsOneWidget);
    expect(find.text('Précédent'), findsOneWidget);
    expect(find.text('Où allez-vous ?'), findsNothing);

    // Retour système : écran précédent, sans confirmation.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Où allez-vous ?'), findsOneWidget);
    expect(find.text('Quitter sans enregistrer ?'), findsNothing);
    expect(cubitOf(tester).state.data.departureCity, 'Paris');
  });

  testWidgets('each screen shows its own body', (tester) async {
    await pumpScreen(tester);
    final cubit = cubitOf(tester);
    const titles = {
      TripWizardStep.when: 'Quand partez-vous ?',
      TripWizardStep.pickup: 'Où vous remet-on les colis ?',
      TripWizardStep.delivery: 'Où récupère-t-on les colis ?',
      TripWizardStep.kilos: 'Combien de kilos emportez-vous ?',
      TripWizardStep.price: 'À quel prix le kilo ?',
      TripWizardStep.itemPrices: 'Des prix par article ?',
      TripWizardStep.content: 'Que prenez-vous dans votre valise ?',
      TripWizardStep.summary: 'Tout est bon ?',
    };
    for (final e in titles.entries) {
      cubit.goTo(e.key);
      await settle(tester);
      expect(find.text(e.value), findsOneWidget, reason: e.key.name);
    }
  });

  testWidgets('closing without any input leaves straight away', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();

    expect(find.text('home-page'), findsOneWidget);
    expect(find.text('Quitter sans enregistrer ?'), findsNothing);
  });

  testWidgets('back on step 1 asks to leave when data changed', (tester) async {
    final moments = useRecordingMoments();
    await pumpScreen(tester);
    cubitOf(tester).update((d) => d.copyWith(departureCity: 'Paris'));
    await settle(tester);

    // Retour système sur l'écran 1 : confirmation, on reste.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);
    await tester.tap(find.text('Continuer la saisie'));
    await tester.pumpAndSettle();
    expect(find.text('Où allez-vous ?'), findsOneWidget);
    expect(find.text('home-page'), findsNothing);

    // La croix demande aussi, et « Quitter » ramène à l'accueil.
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);
    await tester.tap(find.text('Quitter'));
    await tester.pumpAndSettle();
    expect(find.text('home-page'), findsOneWidget);
    // Rester ne compte pas ; quitter, si.
    expect(moments.triggers, [VideoModalTrigger.formAbandoned]);
  });

  group('modèles et brouillons', () {
    late FormDraftStore store;

    setUp(() {
      store = testFormDraftStore();
      if (getIt.isRegistered<FormDraftCubit>()) {
        getIt.unregister<FormDraftCubit>();
      }
      getIt.registerFactoryParam<FormDraftCubit, FormDraftKind, void>(
        (kind, _) => FormDraftCubit(store, analytics, kind),
      );
      if (getIt.isRegistered<PublishKycGateCubit>()) {
        getIt.unregister<PublishKycGateCubit>();
      }
      getIt.registerFactoryParam<PublishKycGateCubit, KycGateSubject, bool>(
        (subject, resumed) => PublishKycGateCubit(
          subject: subject,
          analytics: analytics,
          resumedFromGate: resumed,
        ),
      );
    });

    tearDown(() {
      if (getIt.isRegistered<FormDraftCubit>()) {
        getIt.unregister<FormDraftCubit>();
      }
      if (getIt.isRegistered<PublishKycGateCubit>()) {
        getIt.unregister<PublishKycGateCubit>();
      }
    });

    TripFormDraft wizardDraft(TripWizardData data, TripWizardStep step) =>
        TripFormDraft.fromJson(
          wizardDraftFrom(data, step).toJson(),
          now: DateTime(2026, 12, 11),
        );

    testWidgets('template opens on the date screen, prefilled', (tester) async {
      const template = TripTemplate(
        id: 't1',
        label: 'Paris Dakar',
        departureCity: 'Paris',
        departureCountryCode: 'FR',
        arrivalCity: 'Dakar',
        arrivalCountryCode: 'SN',
        transportMode: 'BOAT',
        capacityUnit: 'SUITCASE_32KG',
        availableKg: 32,
        pricePerKg: null,
        pricingMode: 'MIXED',
        acceptedCategories: [],
        currency: 'EUR',
      );
      await pumpScreen(tester, args: const CreateTripArgs(template: template));
      await settle(tester);

      final cubit = cubitOf(tester);
      expect(cubit.state.step, TripWizardStep.when);
      expect(cubit.state.data.arrivalCity, 'Dakar');
      expect(cubit.state.data.availableKg, 32);
      expect(cubit.state.data.itemPricesOn, isTrue);
      expect(cubit.state.data.pricePerKg, isNotNull);
      expect(cubit.isDirty, isFalse);
      expect(find.textContaining('Paris Dakar'), findsWidgets);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepViewed,
          properties: {
            'step': 2,
            'company': false,
            'gp_pro': false,
            'flow': 'wizard',
          },
        ),
      ).called(1);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepViewed,
          properties: {
            'step': 1,
            'company': false,
            'gp_pro': false,
            'flow': 'wizard',
          },
        ),
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('wizard draft reopens its screen with its recurrence', (
      tester,
    ) async {
      final data = const TripWizardData(
        departureCity: 'Paris',
        departureCountryCode: 'FR',
        arrivalCity: 'Dakar',
        arrivalCountryCode: 'SN',
        recurrence: TripRecurrenceFrequency.weekly,
      ).copyWith(departureDate: DateTime(2026, 12, 19));
      await pumpScreen(
        tester,
        args: CreateTripArgs(
          resumeDraft: wizardDraft(data, TripWizardStep.when),
        ),
      );
      await settle(tester);

      final cubit = cubitOf(tester);
      expect(cubit.state.step, TripWizardStep.when);
      expect(cubit.state.data.departureDate, DateTime(2026, 12, 19));
      // Date limite par défaut recalculée à la reprise.
      expect(cubit.state.data.handoverDeadline, isNotNull);
      final rec = tester
          .element(find.byType(StepWizardScaffold))
          .read<TripRecurrenceCubit>();
      expect(rec.state.enabled, isTrue);
      expect(rec.state.frequency, TripRecurrenceFrequency.weekly);
      expect(rec.state.seriesDates, isNotEmpty);

      // Reprise intacte : la croix sort sans rien demander.
      expect(cubit.isDirty, isFalse);
      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      expect(find.text('home-page'), findsOneWidget);
    });

    testWidgets('exit dialog saves a wizard draft at the current screen', (
      tester,
    ) async {
      final moments = useRecordingMoments();
      await pumpScreen(tester);
      cubitOf(
        tester,
      ).update((d) => d.copyWith(departureCity: 'Paris', arrivalCity: 'Dakar'));
      await settle(tester);

      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('draft-exit-save')));
      await tester.pumpAndSettle();

      expect(find.text('home-page'), findsOneWidget);
      // Formulaire commencé puis quitté sans publier : un moment, avec le
      // corridor déjà saisi.
      expect(moments.triggers, [VideoModalTrigger.formAbandoned]);
      expect(
        const VideoModalCorridor(
          from: 'Paris',
          to: 'dakar',
        ).matches(moments.emitted.single.corridor),
        isTrue,
      );
      final saved = await store.read(FormDraftKind.trip);
      expect(saved, isNotNull);
      expect(saved!.data['wizard'], isTrue);
      expect(saved.step, 0);
      final back = importLocalDraft(TripFormDraft.fromJson(saved.data));
      expect(back.data.departureCity, 'Paris');
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.formDraftSaved,
          properties: {'kind': 'trip', 'step': 0, 'source': 'exit_dialog'},
        ),
      ).called(1);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('exit dialog discards the draft, stay keeps the screen', (
      tester,
    ) async {
      final moments = useRecordingMoments();
      await store.save(FormDraftKind.trip, const {'step': 1});
      await pumpScreen(tester);
      cubitOf(tester).update((d) => d.copyWith(departureCity: 'Paris'));
      await settle(tester);

      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('draft-exit-stay')));
      await tester.pumpAndSettle();
      expect(find.text('Où allez-vous ?'), findsOneWidget);

      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('draft-exit-discard')));
      await tester.pumpAndSettle();

      expect(find.text('home-page'), findsOneWidget);
      expect(moments.triggers, [VideoModalTrigger.formAbandoned]);
      expect(await store.read(FormDraftKind.trip), isNull);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.formDraftDiscarded,
          properties: {'kind': 'trip', 'source': 'exit_dialog'},
        ),
      ).called(1);
    });

    testWidgets('a failed save keeps the traveler on the form', (tester) async {
      final moments = useRecordingMoments();
      final storage = InMemoryFormDraftStorage()..failWrites = true;
      store = testFormDraftStore(storage: storage);
      await pumpScreen(tester);
      cubitOf(tester).update((d) => d.copyWith(departureCity: 'Paris'));
      await settle(tester);

      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('draft-exit-save')));
      await tester.pumpAndSettle();

      expect(find.text('home-page'), findsNothing);
      expect(find.text('Où allez-vous ?'), findsOneWidget);
      expect(moments.emitted, isEmpty);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('kyc gate keeps a wizard draft and returns to the intro', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        args: CreateTripArgs(
          // Départ loin devant : passé, l'écran rouvrirait sur la date.
          resumeDraft: wizardDraft(
            completeWizardData().copyWith(departureDate: DateTime(2030, 6, 19)),
            TripWizardStep.kilos,
          ),
          fromKycGate: true,
        ),
      );
      await settle(tester);

      final publisher = tester
          .element(find.byType(StepWizardScaffold))
          .read<TripWizardPublisher>();
      expect(publisher.resumedFromKycGate, isTrue);
      expect(publisher.kycReturnTo, kycResumeTripRoute);
      expect(publisher.saveLocalDraft, isNotNull);

      expect(await publisher.saveLocalDraft!(), isTrue);
      final saved = await store.read(FormDraftKind.trip);
      expect(FormDraftCubit.isFromKycGate(saved!.data), isTrue);
      expect(saved.data['wizard'], isTrue);
      expect(saved.step, TripWizardStep.kilos.index);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.formDraftSaved,
          properties: {'kind': 'trip', 'step': 4, 'source': 'kyc_gate'},
        ),
      ).called(1);

      // Ce que l'écran des engagements rouvre au retour (`?resume=kyc`) :
      // la même saisie, au même écran, dans le parcours.
      final reopened = importLocalDraft(TripFormDraft.fromJson(saved.data));
      expect(reopened.step, TripWizardStep.kilos);
      expect(reopened.data.arrivalCity, completeWizardData().arrivalCity);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('créer avec l\'IA', () {
    AiResolvedDraft outcome() => const AiResolvedDraft(
      draft: {
        'departureCity': 'Paris',
        'departureCountryCode': 'FR',
        'arrivalCity': 'Abidjan',
        'arrivalCountryCode': 'CI',
        'departureDate': '2030-06-19',
        'departureTime': '15:00',
        'transportMode': 'BOAT',
        'availableKg': 23,
        'capacityUnit': 'SUITCASE_23KG',
        'pricingMode': 'KG',
        'pricePerKg': 10,
        'currency': 'EUR',
        'cardEnabled': true,
        'cashEnabled': true,
      },
    );

    testWidgets('the AI entry is on step 1 of a new trip', (tester) async {
      useAiFormDraft(enabled: true);
      await pumpScreen(tester);
      await settle(tester);
      expect(find.byKey(const Key('ai-entry-cta')), findsOneWidget);

      cubitOf(tester).goTo(TripWizardStep.when);
      await settle(tester);
      expect(find.byKey(const Key('ai-entry-cta')), findsNothing);
    });

    testWidgets('no AI entry when the feature is off or a draft is resumed', (
      tester,
    ) async {
      useAiFormDraft(enabled: false);
      await pumpScreen(tester);
      await settle(tester);
      expect(find.byKey(const Key('ai-entry-cta')), findsNothing);
    });

    testWidgets('no AI entry on a resumed draft', (tester) async {
      useAiFormDraft(enabled: true);
      await pumpScreen(
        tester,
        args: const CreateTripArgs(resumeDraft: TripFormDraft()),
      );
      await settle(tester);
      expect(find.byKey(const Key('ai-entry-cta')), findsNothing);
    });

    testWidgets('an AI fill opens the first incomplete screen, from AI', (
      tester,
    ) async {
      final launcher = useAiFormDraft(enabled: true, outcome: outcome());
      await pumpScreen(tester);
      await settle(tester);

      await tester.tap(find.byKey(const Key('ai-entry-cta')));
      await settle(tester);

      expect(launcher.calls.single.kind, AiFormKind.trip);
      final cubit = cubitOf(tester);
      // Villes, date et heure remplies ; l'IA ne remplit jamais les adresses.
      expect(cubit.state.step, TripWizardStep.pickup);
      expect(cubit.state.data.arrivalCity, 'Abidjan');
      expect(
        cubit.state.data.departureTime,
        const TimeOfDay(hour: 15, minute: 0),
      );
      expect(cubit.state.data.pricePerKg, 10);
      expect(cubit.state.data.fromAi, isTrue);
      expect(cubit.isDirty, isTrue);
      final request = buildWizardCreateRequest(
        cubit.state.data.copyWith(pickup: kPickup, delivery: kDelivery),
        idempotencyKey: 'k',
        saveAsDraft: false,
        hasGrid: false,
        cardUsable: true,
        mobileMoneyUsable: false,
        now: DateTime(2026, 12, 11),
      );
      expect(request.fromAi, isTrue);
      expect(request.transportMode, TransportMode.plane);

      // Retour à l'écran 1 : le bandeau « Reparler » remplace l'entrée.
      cubit.goTo(TripWizardStep.route);
      await settle(tester);
      expect(find.byKey(const Key('ai-filled-banner')), findsOneWidget);
      expect(find.byKey(const Key('ai-entry-cta')), findsNothing);
    });

    testWidgets('an AI sheet closed without result changes nothing', (
      tester,
    ) async {
      useAiFormDraft(enabled: true);
      await pumpScreen(tester);
      await settle(tester);
      await tester.tap(find.byKey(const Key('ai-entry-cta')));
      await settle(tester);
      expect(cubitOf(tester).state.step, TripWizardStep.route);
      expect(cubitOf(tester).isDirty, isFalse);
    });
  });

  group('écran 4', () {
    late _MockPriceSuggestions suggestions;
    late _MockPriceGrid priceGrid;

    setUp(() {
      suggestions = _MockPriceSuggestions();
      priceGrid = _MockPriceGrid();
      when(
        () => suggestions.getSuggestions(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          currency: any(named: 'currency'),
        ),
      ).thenAnswer(
        (_) async => const TripPriceSuggestion(
          currency: 'EUR',
          pricePerKg: 9,
          sampleSize: 12,
        ),
      );
      when(() => priceGrid.getItems()).thenAnswer((_) async => const []);
      getIt.registerFactory<TripPriceSuggestionCubit>(
        () => TripPriceSuggestionCubit(suggestions, analytics),
      );
      getIt.registerFactory<TripWizardGridCubit>(
        () => TripWizardGridCubit(priceGrid),
      );
    });

    tearDown(() {
      getIt.unregister<TripPriceSuggestionCubit>();
      getIt.unregister<TripWizardGridCubit>();
    });

    testWidgets('the route price and the grid are provided by the screen', (
      tester,
    ) async {
      await pumpScreen(tester);
      cubitOf(tester)
        ..update(
          (d) => d.copyWith(
            departureCity: 'Paris',
            departureCountryCode: 'FR',
            arrivalCity: 'Dakar',
            arrivalCountryCode: 'SN',
          ),
        )
        ..goTo(TripWizardStep.price);
      await settle(tester);
      await settle(tester);

      expect(find.text('À quel prix le kilo ?'), findsOneWidget);
      expect(find.byKey(const Key('capacity-price-card')), findsOneWidget);
      expect(cubitOf(tester).state.data.pricePerKg, 9);
      verify(() => priceGrid.getItems()).called(1);

      // Un prix réglé survit au va-et-vient entre les écrans (kilos, prix,
      // prix par article), sans nouvelle lecture de la route ni de la grille.
      await tester.tap(find.byKey(const Key('capacity-price-increase')));
      await settle(tester);
      cubitOf(tester).previous();
      await settle(tester);
      expect(find.text('Combien de kilos emportez-vous ?'), findsOneWidget);
      cubitOf(tester).goTo(TripWizardStep.itemPrices);
      await settle(tester);
      await settle(tester);
      expect(find.text('Des prix par article ?'), findsOneWidget);
      cubitOf(tester).goTo(TripWizardStep.price);
      await settle(tester);
      await settle(tester);

      expect(cubitOf(tester).state.data.pricePerKg, 9.5);
      verify(
        () => suggestions.getSuggestions(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          currency: any(named: 'currency'),
        ),
      ).called(1);
      verifyNever(() => priceGrid.getItems());
    });
  });

  group('écran 6', () {
    late MockAnnouncementBloc announcementBloc;
    late MockStripeAccountBloc stripe;

    setUpAll(SummaryHarness.registerFallbacks);

    setUp(() {
      announcementBloc = MockAnnouncementBloc();
      whenListen(
        announcementBloc,
        const Stream<AnnouncementState>.empty(),
        initialState: AnnouncementInitial(),
      );
      getIt.registerFactory<AnnouncementBloc>(() => announcementBloc);
      stripe = stubStripeAccountBloc(
        state: const StripeAccountReady(
          ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
        ),
      );
      getIt.registerSingleton<StripeAccountBloc>(stripe);
      getIt.registerFactory<MobileMoneyAccountBloc>(() {
        final mm = MockMobileMoneyAccountBloc();
        when(() => mm.state).thenReturn(const MobileMoneyAccountInitial());
        when(() => mm.stream).thenAnswer((_) => const Stream.empty());
        return mm;
      });
      getIt.registerFactory<TripLegsCubit>(() => TripLegsCubit(analytics));
    });

    tearDown(() {
      getIt
        ..unregister<AnnouncementBloc>()
        ..unregister<StripeAccountBloc>()
        ..unregister<MobileMoneyAccountBloc>()
        ..unregister<TripLegsCubit>();
    });

    testWidgets('summary bottom publishes with the real payment flags', (
      tester,
    ) async {
      await pumpScreen(tester);
      verify(
        () =>
            stripe.add(const StripeAccountStatusRefreshed(showProgress: true)),
      ).called(1);
      cubitOf(tester).restore(
        completeWizardData().copyWith(
          departureDate: DateTime(2030, 6, 19),
          handoverDeadline: DateTime(2030, 6, 18, 20),
        ),
        TripWizardStep.summary,
      );
      await settle(tester);
      await settle(tester);

      // Barre du bas : « Précédent » et « Publier le trajet », qui ouvre la
      // feuille de confirmation où « Publier mon trajet » publie.
      expect(find.text('Publier le trajet'), findsOneWidget);
      expect(find.text('Publier mon trajet'), findsNothing);
      expect(find.text('Suivant'), findsNothing);
      await tester.tap(find.byKey(const Key('summary-publish-open')));
      // La feuille finit de monter.
      await settle(tester);
      await settle(tester);
      expect(find.text('Vérifiez votre trajet'), findsOneWidget);
      await tester.tap(find.byKey(const Key('summary-publish')));
      await settle(tester);

      final sent =
          verify(() => announcementBloc.add(captureAny())).captured.single
              as AnnouncementCreateRequested;
      expect(sent.acceptedPaymentMethods, ['STRIPE', 'CASH']);
    });

    testWidgets('local draft is cleared after a successful publication', (
      tester,
    ) async {
      final store = testFormDraftStore();
      await store.save(FormDraftKind.trip, const {'step': 1});
      getIt.registerFactoryParam<FormDraftCubit, FormDraftKind, void>(
        (kind, _) => FormDraftCubit(store, analytics, kind),
      );
      addTearDown(() => getIt.unregister<FormDraftCubit>());
      final states = StreamController<AnnouncementState>.broadcast();
      addTearDown(states.close);
      getIt.unregister<AnnouncementBloc>();
      final bloc = MockAnnouncementBloc();
      whenListen(bloc, states.stream, initialState: AnnouncementInitial());
      getIt.registerFactory<AnnouncementBloc>(() => bloc);
      getIt.registerFactoryParam<TripSeriesCubit, AnnouncementModel, void>(
        (a, _) => TripSeriesCubit(
          a,
          _MockAnnouncements(),
          _MockTemplates(),
          analytics,
        ),
      );
      addTearDown(() => getIt.unregister<TripSeriesCubit>());

      await pumpScreen(tester);
      expect(await store.read(FormDraftKind.trip), isNotNull);
      states.add(
        AnnouncementCreated(
          AnnouncementModel(
            id: 'a1',
            travelerId: 't1',
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            departureDate: DateTime(2030, 6, 19),
            availableKg: 23,
            totalKg: 23,
            pricePerKg: 8,
            status: 'ACTIVE',
            createdAt: DateTime(2030),
            updatedAt: DateTime(2030),
          ),
        ),
      );
      await settle(tester);
      await settle(tester);

      expect(await store.read(FormDraftKind.trip), isNull);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('trajet créé, option « achats en ligne » en route : la croix '
        'n\'offre pas de garder un brouillon déjà publié', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(true);
      addTearDown(resetShoppingFlagForTest);
      final fakes = registerShoppingOptionFakes();
      addTearDown(() => getIt.unregister<ShoppingOptionDraftCubit>());
      when(
        () => fakes.shopping.lastTripOption(),
      ).thenAnswer((_) async => readyShoppingOption);
      final answer = Completer<TripShoppingOption>();
      when(
        () => fakes.shopping.saveTripOption(any(), any()),
      ).thenAnswer((_) => answer.future);
      final states = StreamController<AnnouncementState>.broadcast();
      addTearDown(states.close);
      getIt.unregister<AnnouncementBloc>();
      final bloc = MockAnnouncementBloc();
      whenListen(bloc, states.stream, initialState: AnnouncementInitial());
      getIt
        ..registerFactory<AnnouncementBloc>(() => bloc)
        ..registerFactoryParam<TripSeriesCubit, AnnouncementModel, void>(
          (a, _) => TripSeriesCubit(
            a,
            _MockAnnouncements(),
            _MockTemplates(),
            analytics,
          ),
        );
      addTearDown(() => getIt.unregister<TripSeriesCubit>());

      await pumpScreen(tester);
      cubitOf(tester)
        ..restore(completeWizardData(), TripWizardStep.summary)
        // Saisie modifiée : la croix demanderait quoi en faire.
        ..update((d) => d.copyWith(pricePerKg: 9.5));
      await settle(tester);
      states.add(
        AnnouncementCreated(
          AnnouncementModel(
            id: 'a1',
            travelerId: 't1',
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            departureDate: DateTime(2030, 6, 19),
            availableKg: 23,
            totalKg: 23,
            pricePerKg: 8,
            status: 'ACTIVE',
            transportMode: TransportMode.plane,
            createdAt: DateTime(2030),
            updatedAt: DateTime(2030),
          ),
        ),
      );
      await settle(tester);
      final publish = tester.widget<DonyButton>(
        find.byKey(const Key('summary-publish-open')),
      );
      expect(publish.isLoading, isTrue);
      expect(find.byType(DonySuccessScreen), findsNothing);

      await tester.tap(find.byTooltip('Fermer'));
      await settle(tester);
      await settle(tester);
      expect(find.byType(CreateTripWizardScreen), findsOneWidget);
      expect(find.text('Quitter sans enregistrer ?'), findsNothing);

      answer.complete(readyShoppingOption);
      await settle(tester);
      await settle(tester);
      expect(find.byType(DonySuccessScreen), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('next on step 5 goes to the summary', (tester) async {
      await pumpScreen(tester);
      cubitOf(tester).restore(completeWizardData(), TripWizardStep.content);
      await settle(tester);
      await tester.tap(find.text('Suivant'));
      await settle(tester);
      expect(cubitOf(tester).state.step, TripWizardStep.summary);
    });
  });

  group('écran 5', () {
    late _MockContentCategories categories;

    setUp(() {
      categories = _MockContentCategories();
      when(() => categories.getCategories()).thenAnswer(
        (_) async => const [
          ContentCategory(code: 'JEUX', label: 'Jeux de société', emoji: 'x'),
          ContentCategory(code: 'AUTRE', label: 'Autre', emoji: 'y'),
        ],
      );
      getIt.registerFactory<TripWizardContentCatalogCubit>(
        () => TripWizardContentCatalogCubit(categories),
      );
    });

    tearDown(() => getIt.unregister<TripWizardContentCatalogCubit>());

    Future<void> openContent(WidgetTester tester) async {
      await pumpScreen(tester);
      cubitOf(tester).goTo(TripWizardStep.content);
      await settle(tester);
      await settle(tester);
    }

    testWidgets('the catalog is read once and survives back and forth', (
      tester,
    ) async {
      await openContent(tester);

      expect(find.text('Jeux de société'), findsNWidgets(2));
      cubitOf(tester).previous();
      await settle(tester);
      cubitOf(tester).goTo(TripWizardStep.content);
      await settle(tester);

      expect(find.text('Jeux de société'), findsNWidgets(2));
      verify(() => categories.getCategories()).called(1);
    });

    testWidgets('skip is only on step 5, goes to summary and logs skipped', (
      tester,
    ) async {
      await pumpScreen(tester);
      expect(find.byKey(const Key('content-skip')), findsNothing);

      cubitOf(tester).goTo(TripWizardStep.content);
      await settle(tester);
      expect(find.text('Passer'), findsOneWidget);

      await tester.tap(find.byKey(const Key('content-skip')));
      await settle(tester);

      expect(cubitOf(tester).state.step, TripWizardStep.summary);
      expect(find.text('Tout est bon ?'), findsOneWidget);
      expect(find.byKey(const Key('content-skip')), findsNothing);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepSkipped,
          properties: {'step': 8, 'flow': 'wizard'},
        ),
      ).called(1);
    });

    testWidgets('skip keeps what was chosen', (tester) async {
      await openContent(tester);
      await tester.tap(
        find.byKey(const Key('content-accepted-Jeux de société')),
      );
      await settle(tester);

      await tester.tap(find.byKey(const Key('content-skip')));
      await settle(tester);

      expect(cubitOf(tester).state.data.accepted, ['Jeux de société']);
    });

    testWidgets('next with nothing chosen goes to the summary', (tester) async {
      await openContent(tester);

      await tester.tap(find.text('Suivant'));
      await settle(tester);

      expect(cubitOf(tester).state.step, TripWizardStep.summary);
      expect(find.text('Une information manque'), findsNothing);
    });

    testWidgets('skip fits next to the title in English at 390 dp', (
      tester,
    ) async {
      await pumpScreen(tester, locale: AppL10n.en);
      cubitOf(tester).goTo(TripWizardStep.content);
      await settle(tester);

      expect(find.text('Skip'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('tripWizardSubtitle', () {
    test('needs both cities', () {
      expect(tripWizardSubtitle(const TripWizardData(), 'fr'), isNull);
      expect(
        tripWizardSubtitle(const TripWizardData(departureCity: 'Paris'), 'fr'),
        isNull,
      );
      expect(
        tripWizardSubtitle(
          const TripWizardData(departureCity: 'Paris', arrivalCity: ' '),
          'fr',
        ),
        isNull,
      );
    });

    test('cities only, then with the date', () {
      const cities = TripWizardData(
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
      );
      expect(tripWizardSubtitle(cities, 'fr'), 'Paris → Dakar');
      expect(
        tripWizardSubtitle(
          cities.copyWith(departureDate: DateTime(2026, 12, 19)),
          'en',
        ),
        'Paris → Dakar · Sat, Dec 19',
      );
    });
  });
}
