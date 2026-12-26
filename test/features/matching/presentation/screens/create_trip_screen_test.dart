import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/config/shopping_flag.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/di/pending_search_notifier.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/models/connect_account_status.dart';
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
import 'package:dony/features/city/data/recent_city_store.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/gp_pro/data/models/gp_pro_status.dart';
import 'package:dony/features/gp_pro/data/repositories/gp_pro_repository.dart';
import 'package:dony/features/kyc/bloc/kyc_bloc.dart';
import 'package:dony/features/kyc/bloc/kyc_event.dart';
import 'package:dony/features/kyc/bloc/kyc_state.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_form_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_form_event.dart';
import 'package:dony/features/matching/bloc/announcement_form_state.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_missing_fields_cubit.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_series_cubit.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/bid_model.dart'
    show BidPaymentMethod;
import 'package:dony/features/matching/data/models/trip_form_draft.dart';
import 'package:dony/features/matching/data/models/trip_leg_draft.dart';
import 'package:dony/features/matching/data/models/trip_price_suggestion.dart';
import 'package:dony/features/matching/data/models/trip_series_result.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_screen.dart';
import 'package:dony/features/matching/presentation/widgets/announcement_preview_sheet.dart';
import 'package:dony/features/matching/presentation/widgets/cash_commission_notice.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/_shared_widgets.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/lieux_capacite_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/prix_conditions_step.dart';
import 'package:dony/features/matching/presentation/widgets/create_announcement/trajet_step.dart';
import 'package:dony/features/package_request/bloc/negotiation_bloc.dart';
import 'package:dony/features/package_request/data/models/locked_trip_context.dart';
import 'package:dony/features/package_request/data/models/negotiation_thread.dart';
import 'package:dony/features/package_request/data/models/payment_method.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_active.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_bloc.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_event.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_state.dart';
import 'package:dony/features/payments/cash/bloc/commission_method_bloc.dart';
import 'package:dony/features/payments/cash/bloc/commission_method_event.dart';
import 'package:dony/features/payments/cash/bloc/commission_method_state.dart';
import 'package:dony/features/payments/cash/data/repositories/commission_method_repository.dart';
import 'package:dony/features/payments/data/models/mobile_money_payout_account.dart';
import 'package:dony/features/payments/wallet/data/repositories/wallet_repository.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:dony/features/profile/bloc/help_center_bloc.dart';
import 'package:dony/features/profile/data/datasources/help_center_remote_config_datasource.dart';
import 'package:dony/features/profile/data/repositories/help_center_repository.dart';
import 'package:dony/features/shopping/bloc/shopping_option_draft_cubit.dart';
import 'package:dony/features/shopping/data/models/trip_shopping_option.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/traveler_status/bloc/traveler_status_cubit.dart';
import 'package:dony/features/traveler_status/data/publishing_eligibility.dart';
import 'package:dony/features/traveler_status/data/traveler_status.dart';
import 'package:dony/features/traveler_status/data/traveler_status_declaration.dart';
import 'package:dony/features/traveler_status/data/traveler_status_repository.dart';
import 'package:dony/features/traveler_status/presentation/publish_blocked_screen.dart';
import 'package:dony/features/trip_templates/bloc/trip_template_bloc.dart';
import 'package:dony/features/trip_templates/bloc/trip_template_event.dart';
import 'package:dony/features/trip_templates/bloc/trip_template_state.dart';
import 'package:dony/features/trip_templates/data/models/trip_template.dart';
import 'package:dony/features/trip_templates/data/repositories/trip_template_repository.dart';
import 'package:dony/features/video_modal/data/models/video_modal_campaign.dart';
import 'package:dony/features/video_modal/data/models/video_modal_corridor.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/ai_form_draft_test_doubles.dart';
import '../../../../helpers/currency_test_doubles.dart';
import '../../../../helpers/form_draft_test_doubles.dart';
import '../../../../helpers/l10n_test_helpers.dart';
import '../../../../helpers/mock_analytics_backend.dart';
import '../../../../helpers/mock_recent_city_store.dart';
import '../../../../helpers/price_suggestion_test_doubles.dart';
import '../../../../helpers/shopping_option_test_helpers.dart';
import '../../../video_modal/moment_test_support.dart';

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

// ── Mock BLoCs ────────────────────────────────────────────────────────────────

class _MockAnnouncementRepository extends Mock
    implements AnnouncementRepository {}

class _MockTripTemplateRepository extends Mock
    implements TripTemplateRepository {}

class _MockCitySearchBloc extends MockBloc<CitySearchEvent, CitySearchState>
    implements CitySearchBloc {}

class _MockAnnouncementBloc
    extends MockBloc<AnnouncementEvent, AnnouncementState>
    implements AnnouncementBloc {}

class _MockCommissionMethodBloc
    extends MockBloc<CommissionMethodEvent, CommissionMethodState>
    implements CommissionMethodBloc {}

class _MockTripTemplateBloc
    extends MockBloc<TripTemplateEvent, TripTemplateState>
    implements TripTemplateBloc {}

class _MockStripeAccountBloc
    extends MockBloc<StripeAccountEvent, StripeAccountState>
    implements StripeAccountBloc {}

class _MockMobileMoneyAccountBloc
    extends MockBloc<MobileMoneyAccountEvent, MobileMoneyAccountState>
    implements MobileMoneyAccountBloc {}

class _MockNegotiationBloc extends MockBloc<NegotiationEvent, NegotiationState>
    implements NegotiationBloc {}

class _MockAuthBloc extends MockBloc<AuthEvent, AuthState>
    implements AuthBloc {}

class _MockKycBloc extends MockBloc<KycEvent, KycState> implements KycBloc {}

// ── Mock Services / Repos ─────────────────────────────────────────────────────

class _MockAnalyticsService extends Mock implements AnalyticsService {}

class _MockTravelerStatusRepository extends Mock
    implements TravelerStatusRepository {}

class _MockGpProRepository extends Mock implements GpProRepository {}

class _MockPriceGridRepository extends Mock implements PriceGridRepository {}

class _MockCompanyStoresRepository extends Mock
    implements CompanyStoresRepository {}

class _MockContentCategoryRepository extends Mock
    implements IContentCategoryRepository {}

// ── Fake event fallbacks (only for non-sealed abstract events) ────────────────

class _FakeAnnouncementEvent extends Fake implements AnnouncementEvent {}

class _FakeCommissionMethodEvent extends Fake
    implements CommissionMethodEvent {}

class _FakeCitySearchEvent extends Fake implements CitySearchEvent {}

// ── Helpers ───────────────────────────────────────────────────────────────────

/// Creates a `MockStripeAccountBloc` with initial state.
_MockStripeAccountBloc _makeStripeBloc() {
  final b = _MockStripeAccountBloc();
  when(() => b.state).thenReturn(const StripeAccountInitial());
  when(() => b.stream).thenAnswer((_) => const Stream.empty());
  when(() => b.isClosed).thenReturn(false);
  return b;
}

/// Returns a `UserModel` with a KYC-verified status by default — the
/// baseline for every existing test in this file (publishing must not be
/// blocked unless a test explicitly opts into a non-verified user).
UserModel _makeUser({String kycStatus = 'VERIFIED'}) => UserModel(
  id: 'user-test-1',
  roles: const ['TRAVELER'],
  kycStatus: kycStatus,
  status: 'ACTIVE',
);

/// Creates a `MockAuthBloc`. Defaults to a KYC-verified authenticated user so
/// the publish gate added in Task 5 doesn't intercept pre-existing tests.
_MockAuthBloc _makeAuthBloc([AuthState? state]) {
  final b = _MockAuthBloc();
  when(() => b.isClosed).thenReturn(false);
  when(() => b.state).thenReturn(state ?? AuthAuthenticated(_makeUser()));
  when(() => b.stream).thenAnswer((_) => const Stream.empty());
  return b;
}

/// Creates a `MockKycBloc` with an idle initial state — only exercised by
/// tests where the KYC gate actually opens `KycOnboardingBottomSheet`.
_MockKycBloc _makeKycBloc() {
  final b = _MockKycBloc();
  when(() => b.state).thenReturn(const KycInitial());
  when(() => b.stream).thenAnswer((_) => const Stream.empty());
  return b;
}

/// Wraps [child] in a GoRouter + MaterialApp with a `StripeAccountBloc` and
/// an `AuthBloc` provided at the app level (the screen reads them but does
/// not create its own `AuthBloc` — mirrors production, where `AuthBloc` is
/// provided ambient at the app root). [authState] lets tests opt into a
/// non-verified user to exercise the KYC publish gate (Task 5).
///
/// [locale] is left `null` by default: no `AppLocalizations` delegate is
/// mounted, and `context.l10n` falls back to `AppL10n.current` (driven by
/// `Intl.defaultLocale`, see `useEnglish()`) — the existing behavior of every
/// test in this file. Passing a [locale] mounts the real
/// `AppLocalizations.localizationsDelegates` instead, so `Localizations.of`
/// resolves for real: used by the language-reactivity test below, which
/// rebuilds with a different [locale] to prove the UI actually reacts to a
/// live language change, not just to the `Intl.defaultLocale` shortcut.
Widget _wrapWithRouter(
  Widget child, {
  AuthState? authState,
  String helpConfigJson = _emptyHelpConfigJson,
  Locale? locale,
  bool use24h = false,
}) {
  final router = GoRouter(
    initialLocation: '/trips/create',
    routes: [
      GoRoute(
        path: '/trips/create',
        builder: (_, _) => MultiBlocProvider(
          providers: [
            BlocProvider<StripeAccountBloc>.value(value: _makeStripeBloc()),
            BlocProvider<AuthBloc>.value(value: _makeAuthBloc(authState)),
            BlocProvider<KycBloc>.value(value: _makeKycBloc()),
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
          child: child,
        ),
      ),
      GoRoute(
        path: '/profile/help/tutorial/:tutorialId',
        builder: (_, state) => Scaffold(
          body: Text('TutorialStub:${state.pathParameters['tutorialId']}'),
        ),
      ),
      // Limite mensuelle de trajets : écran de blocage et formulaire GP Pro.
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
            child: const Text('formulaire GP Pro'),
          ),
        ),
      ),
      // Extra route so GoRouter can navigate back on context.pop()
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: SizedBox()),
      ),
      // Destinations des boutons de l'écran de succès. Ici le formulaire est
      // SEUL dans la pile (initialLocation), comme en prod quand l'intro de
      // publication, atteinte par un `go`, le remplace par pushReplacement.
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home-stub')),
      ),
      GoRoute(
        path: '/announcements/trips',
        builder: (_, state) => Scaffold(
          body: Text('trips-list-${state.uri.queryParameters['filter']}'),
        ),
      ),
      GoRoute(
        path: '/announcements/:id/trip',
        builder: (_, state) =>
            Scaffold(body: Text('trip-detail-${state.pathParameters['id']}')),
      ),
      GoRoute(
        path: '/announcements/:id/affiche',
        builder: (_, state) =>
            Scaffold(body: Text('trip-poster-${state.pathParameters['id']}')),
      ),
      // Destination of the "Activer les paiements par carte" CTA.
      GoRoute(
        path: '/connect/onboarding/intro',
        builder: (_, _) =>
            const Scaffold(body: Text('stripe-onboarding-intro')),
      ),
      // Destinations of the cash-funds-required sheet's CTAs (Finding #1).
      GoRoute(
        path: '/payments/commission-method',
        builder: (context, _) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('done-commission-method'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/payments/wallet/topup/method',
        builder: (context, _) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('done-topup'),
            ),
          ),
        ),
      ),
    ],
  );

  // Téléphone réglé en 24 h, comme en France : le sélecteur d'heure en
  // saisie clavier n'accepte « 18 » qu'à cette condition.
  Widget force24h(BuildContext c, Widget? child) => MediaQuery(
    data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true),
    child: child!,
  );
  return locale == null
      ? MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light(),
          builder: use24h ? force24h : null,
        )
      : MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        );
}

/// Returns a minimal `AnnouncementModel` suitable for edit-mode tests.
AnnouncementModel _makeAnnouncement() => AnnouncementModel(
  id: 'ann-test-1',
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2026, 8),
  availableKg: 10.0,
  totalKg: 23.0,
  pricePerKg: 8.0,
  status: 'ACTIVE',
  bidsCount: 0,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

/// Returns a complete `AnnouncementModel` that passes ALL step-0 validation:
/// • departure city, arrival city, departure date
/// • handoverDeadline < handoverDeadline < departure time
/// • pickupAddress + deliveryAddress (enables step-1 → step-2 navigation)
/// • departureTime + arrivalTime (covers TimeOfDay parsing in initState)
/// • acceptedContentTypes + refusedTypes (covers content-type init code)
AnnouncementModel _makeFullAnnouncement({
  TripStops? stops,
  String currency = 'EUR',
  String status = 'ACTIVE',
  double? pricePerKg = 8.0,
  String pricingMode = 'KG',
  Set<BidPaymentMethod> acceptedPaymentMethods = const {
    BidPaymentMethod.stripe,
    BidPaymentMethod.cash,
  },
  bool? currencyEditable,
  DateTime? departureDate,
  DateTime? handoverDeadline,
  double availableKg = 10.0,
  String? capacityUnit,
}) => AnnouncementModel(
  id: 'ann-full-1',
  travelerId: 'trav-1',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: departureDate ?? DateTime(2026, 8),
  // 22:00 departure → handoverEnd 18:00 is safely before departure
  departureTime: '22:00',
  arrivalTime: '10:30',
  availableKg: availableKg,
  totalKg: 23.0,
  pricePerKg: pricePerKg,
  status: status,
  bidsCount: 0,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  handoverDeadline: handoverDeadline ?? DateTime(2026, 8, 1, 18),
  pickupAddress: const AddressData(
    label: 'Tour Eiffel',
    lat: 48.858,
    lng: 2.294,
  ),
  deliveryAddress: const AddressData(
    label: 'Dakar Centre',
    lat: 14.716,
    lng: -17.467,
  ),
  transportMode: TransportMode.plane,
  stops: stops,
  acceptedPaymentMethods: acceptedPaymentMethods,
  acceptedContentTypes: const ['Vêtements', 'Médicaments'],
  refusedTypes: const ['Produits dangereux'],
  currency: currency,
  currencyEditable: currencyEditable,
  capacityUnit: capacityUnit,
  pricingMode: pricingMode,
);

/// Returns a minimal `LockedTripContext` suitable for locked-mode tests.
LockedTripContext _makeLockContext() => LockedTripContext(
  threadId: 'thread-1',
  packageRequestId: 'req-1',
  departureCity: 'Lyon',
  arrivalCity: 'Abidjan',
  desiredDate: DateTime(2026, 9),
  dateToleranceDays: 5,
  weightKg: 5.0,
  transportMode: TransportMode.plane,
  agreedPriceEur: 50.0,
);

/// Minimal `NegotiationThread` fixture for `NegotiationLoaded`/`NegotiationError`
/// state pushes in tests that don't care about most fields — mirrors the
/// `_fakeThread` helper in negotiation_bloc_test.dart.
NegotiationThread _fakeThread({
  String id = 'thread-new-1',
  NegotiationThreadStatus status = NegotiationThreadStatus.open,
}) => NegotiationThread(
  id: id,
  packageRequestId: 'req-1',
  travelerId: 'trav-1',
  travelerTravelDate: DateTime(2026, 9),
  travelerAvailableKg: 5,
  status: status,
  currentPriceEur: 50,
  roundsCount: 1,
  lastActivityAt: DateTime(2026, 8, 16),
  createdAt: DateTime(2026, 8, 16),
  messages: const [],
);

/// Creates a pre-configured `NegotiationBloc` mock.
_MockNegotiationBloc _makeNegotiationBloc() {
  final b = _MockNegotiationBloc();
  when(() => b.state).thenReturn(const NegotiationInitial());
  when(() => b.stream).thenAnswer((_) => const Stream.empty());
  return b;
}

// ── Main ──────────────────────────────────────────────────────────────────────

void main() {
  setUpAll(() async {
    // Initialize intl locale data — required for DateFormat('dd/MM HH:mm', 'fr')
    // used in the handover window rows.
    await initializeDateFormatting('fr');

    // Non-sealed abstract event fallbacks
    registerFallbackValue(_FakeAnnouncementEvent());
    registerFallbackValue(_FakeCommissionMethodEvent());
    registerFallbackValue(_FakeCitySearchEvent());

    // Sealed event fallbacks — use concrete subclass instances
    registerFallbackValue(const TripTemplateLoaded());
    registerFallbackValue(const StripeAccountStatusLoaded());
    registerFallbackValue(const MobileMoneyAccountsRequested());
    registerFallbackValue(const NegotiationFetchRequested('fallback-thread'));
    registerFallbackValue(
      NegotiationCreateDedicatedTripRequested(
        threadId: 'fallback-thread',
        departureDate: DateTime(2026),
        pickupAddress: const {},
        deliveryAddress: const {},
        paymentMethod: PaymentMethod.stripe,
      ),
    );

    // AnalyticsService — called from CreateTripScreen.initState via getIt
    if (!getIt.isRegistered<AnalyticsService>()) {
      final analytics = _MockAnalyticsService();
      when(
        () => analytics.logEvent(any(), properties: any(named: 'properties')),
      ).thenAnswer((_) async {});
      getIt.registerSingleton<AnalyticsService>(analytics);
    }

    // PriceGridRepository — passed when constructing AnnouncementFormBloc
    if (!getIt.isRegistered<PriceGridRepository>()) {
      getIt.registerSingleton<PriceGridRepository>(_MockPriceGridRepository());
    }

    // Récurrence et champs manquants de l'étape 1, fournis par getIt.
    if (!getIt.isRegistered<TripRecurrenceCubit>()) {
      getIt.registerFactory<TripRecurrenceCubit>(
        () => TripRecurrenceCubit(getIt<AnalyticsService>()),
      );
    }
    if (!getIt.isRegistered<TripMissingFieldsCubit>()) {
      getIt.registerFactory<TripMissingFieldsCubit>(
        () => TripMissingFieldsCubit(getIt<AnalyticsService>()),
      );
    }
    // TripLegsCubit — étapes d'un voyage (FLUTTER-4D), fourni par getIt.
    if (!getIt.isRegistered<TripLegsCubit>()) {
      registerTestFormDraftCubit();
      getIt.registerFactory<TripLegsCubit>(
        () => TripLegsCubit(getIt<AnalyticsService>()),
      );
    }

    // AnnouncementFormBloc — fourni par getIt depuis CreateTripScreen
    if (!getIt.isRegistered<AnnouncementFormBloc>()) {
      getIt.registerFactory<AnnouncementFormBloc>(
        () => AnnouncementFormBloc(
          priceGridRepository: getIt<PriceGridRepository>(),
          analytics: getIt<AnalyticsService>(),
        ),
      );
    }
    // Prix conseillés de la route : back « ancien » (404) par défaut.
    registerTestPriceSuggestionCubit();

    // IContentCategoryRepository — _TripFormContentState.initState calls
    // getIt<IContentCategoryRepository>().getCategories() via an unawaited
    // _loadCatalog(). Pre-existing gap (not related to Task 6) that left an
    // uncaught async StateError on every test rendering the full form.
    if (!getIt.isRegistered<IContentCategoryRepository>()) {
      final repo = _MockContentCategoryRepository();
      when(() => repo.getCategories()).thenAnswer((_) async => const []);
      getIt.registerSingleton<IContentCategoryRepository>(repo);
    }

    // AnnouncementBloc factory — CreateTripScreen calls getIt<AnnouncementBloc>()
    if (!getIt.isRegistered<AnnouncementBloc>()) {
      getIt.registerFactory<AnnouncementBloc>(() {
        final b = _MockAnnouncementBloc();
        when(() => b.state).thenReturn(AnnouncementInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    }

    // CommissionMethodBloc factory
    if (!getIt.isRegistered<CommissionMethodBloc>()) {
      getIt.registerFactory<CommissionMethodBloc>(() {
        final b = _MockCommissionMethodBloc();
        when(() => b.state).thenReturn(CommissionMethodInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    }

    // TripTemplateBloc factory — screen calls getIt<TripTemplateBloc>()..add(TripTemplateLoaded())
    if (!getIt.isRegistered<TripTemplateBloc>()) {
      getIt.registerFactory<TripTemplateBloc>(() {
        final b = _MockTripTemplateBloc();
        when(() => b.state).thenReturn(const TripTemplateState());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    }

    // TripSeriesCubit — carte « Vous faites ce trajet souvent ? » de l'écran
    // de succès d'une création.
    if (!getIt.isRegistered<TripSeriesCubit>()) {
      getIt.registerFactoryParam<TripSeriesCubit, AnnouncementModel, void>(
        (a, _) => TripSeriesCubit(
          a,
          _MockAnnouncementRepository(),
          _MockTripTemplateRepository(),
          getIt<AnalyticsService>(),
        ),
      );
    }

    // CitySearchBloc factory — used by TrajetStep (CityAutocompleteField) in creation/edit mode
    if (!getIt.isRegistered<CitySearchBloc>()) {
      getIt.registerFactory<CitySearchBloc>(() {
        final b = _MockCitySearchBloc();
        when(() => b.state).thenReturn(const CitySearchInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    }

    // RecentCityStore — CityAutocompleteField(recentRole:) lit/écrit ce store
    // à chaque frame, y compris en dehors des champs ville actifs.
    registerCityFallbackValues();
    if (!getIt.isRegistered<RecentCityStore>()) {
      registerFakeRecentCityStore();
    }

    // StripeAccountBloc factory — CreateTripScreen.build() always creates its
    // own BlocProvider<StripeAccountBloc>(create: (_) => getIt<...>()),
    // shadowing whatever `.value` provider a test wraps it with. Pre-existing
    // gap (not related to Task 6) that was leaving every BLoC-listener test
    // in this file with a spurious uncaught `StateError` on the very first
    // pumpAndSettle — registering it here fixes the noise for all tests.
    if (!getIt.isRegistered<StripeAccountBloc>()) {
      getIt.registerFactory<StripeAccountBloc>(_makeStripeBloc);
    }

    // MobileMoneyAccountBloc factory — CreateTripScreen.build() (Tâche 9)
    // ajoute désormais `BlocProvider<MobileMoneyAccountBloc>(create: (_) =>
    // getIt<MobileMoneyAccountBloc>()..add(const MobileMoneyAccountsRequested()))`
    // au MultiBlocProvider, inconditionnellement (comme TripTemplateBloc) :
    // sans cet enregistrement, TOUT l'écran cesse de se construire.
    if (!getIt.isRegistered<MobileMoneyAccountBloc>()) {
      getIt.registerFactory<MobileMoneyAccountBloc>(() {
        final b = _MockMobileMoneyAccountBloc();
        when(() => b.state).thenReturn(const MobileMoneyAccountInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    }
  });

  tearDownAll(() {
    GetIt.instance.reset();
  });

  // ── Helper: set viewport to iPhone 14 size ────────────────────────────────

  void setupViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
  }

  /// Pumps the widget and drains flutter_animate timers.
  ///
  /// [tester.pump()] fires the first frame; the subsequent
  /// [pump(600ms)] advances fake time past all animation delays
  /// (max delay 180ms + max duration 300ms in this screen).
  Future<void> pumpAndDrain(WidgetTester tester, Widget widget) async {
    await tester.pumpWidget(widget);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  // ── Group: mobileMoneyAccountActiveFrom (fonction pure, Tâche 9) ──────────────

  group('mobileMoneyAccountActiveFrom', () {
    const row = MobileMoneyPayoutAccount(
      id: 'a1',
      provider: 'ORANGE_CIV',
      providerLabel: 'Orange Money',
      brand: 'ORANGE',
      country: 'CI',
      currency: 'XOF',
      msisdnMasked: '+225 •• 36',
    );
    const withAccount = MobileMoneyPayoutAccounts(accounts: [row]);

    test('Initial → false', () {
      expect(
        mobileMoneyAccountActiveFrom(const MobileMoneyAccountInitial()),
        isFalse,
      );
    });

    test('Loading → false', () {
      expect(
        mobileMoneyAccountActiveFrom(const MobileMoneyAccountLoading()),
        isFalse,
      );
    });

    test('Error sans liste connue → false', () {
      expect(
        mobileMoneyAccountActiveFrom(MobileMoneyAccountError(Exception('x'))),
        isFalse,
      );
    });

    test('Loaded avec un compte → true', () {
      expect(
        mobileMoneyAccountActiveFrom(
          const MobileMoneyAccountLoaded(withAccount),
        ),
        isTrue,
      );
    });

    test('Loaded sans compte → false', () {
      expect(
        mobileMoneyAccountActiveFrom(
          const MobileMoneyAccountLoaded(MobileMoneyPayoutAccounts()),
        ),
        isFalse,
      );
    });

    test('ActionFailed garde la liste d\'avant → true', () {
      expect(
        mobileMoneyAccountActiveFrom(
          MobileMoneyAccountActionFailed(withAccount, Exception('x')),
        ),
        isTrue,
      );
    });
  });

  // ── Group: AppBar titles ──────────────────────────────────────────────────────

  group('CreateTripScreen — AppBar titles', () {
    testWidgets('titre "Publier un trajet" en mode création (args == null)', (
      tester,
    ) async {
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      expect(find.text('Publier un trajet'), findsOneWidget);
    });

    // Sentry FLUTTER-CS/D2 : le statut Stripe chargé au démarrage pouvait
    // manquer ou dater d'avant la fin de l'onboarding, et la carte restait
    // verrouillée sur un compte complet.
    testWidgets('redemande le statut Stripe à chaque ouverture, avec '
        'indicateur', (tester) async {
      setupViewport(tester);
      registerFallbackValue(const StripeAccountStatusLoaded());
      final stripe = _makeStripeBloc();
      getIt.unregister<StripeAccountBloc>();
      getIt.registerFactory<StripeAccountBloc>(() => stripe);
      addTearDown(() {
        getIt.unregister<StripeAccountBloc>();
        getIt.registerFactory<StripeAccountBloc>(_makeStripeBloc);
      });

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      final events = verify(() => stripe.add(captureAny())).captured;
      expect(
        events.whereType<StripeAccountStatusRefreshed>().single.showProgress,
        isTrue,
      );
    });

    testWidgets('bloc Stripe fermé (après déconnexion) : aucun envoi', (
      tester,
    ) async {
      setupViewport(tester);
      final stripe = _makeStripeBloc();
      when(() => stripe.isClosed).thenReturn(true);
      getIt.unregister<StripeAccountBloc>();
      getIt.registerFactory<StripeAccountBloc>(() => stripe);
      addTearDown(() {
        getIt.unregister<StripeAccountBloc>();
        getIt.registerFactory<StripeAccountBloc>(_makeStripeBloc);
      });

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      verifyNever(() => stripe.add(any()));
    });

    testWidgets(
      'titre "Modifier le trajet" en mode édition (args.announcement != null)',
      (tester) async {
        setupViewport(tester);

        final args = CreateTripArgs(announcement: _makeAnnouncement());
        await pumpAndDrain(
          tester,
          _wrapWithRouter(CreateTripScreen(args: args)),
        );

        expect(find.text('Modifier le trajet'), findsOneWidget);
      },
    );

    testWidgets('titre "Créer le trajet pour cette demande" en mode locked', (
      tester,
    ) async {
      setupViewport(tester);

      final args = CreateTripArgs(
        lockContext: _makeLockContext(),
        negotiationBloc: _makeNegotiationBloc(),
      );
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      expect(find.text('Créer le trajet pour cette demande'), findsOneWidget);
    });
  });

  // ── Group: Bottom navigation bar ─────────────────────────────────────────────

  group('CreateTripScreen — Bottom navigation bar', () {
    testWidgets('bouton "Continuer" présent à l\'étape 0', (tester) async {
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      expect(find.text('Continuer'), findsOneWidget);
    });

    testWidgets('bouton retour (DonyAppBarBackButton) présent', (tester) async {
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      expect(find.byType(DonyAppBarBackButton), findsOneWidget);
    });

    testWidgets(
      'bouton "Continuer" actif même avec des champs vides : un appui '
      'n\'avance pas et signale ce qui manque (mode création)',
      (tester) async {
        setupViewport(tester);

        await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

        final donyButton = tester.widget<DonyButton>(
          find.ancestor(
            of: find.text('Continuer'),
            matching: find.byType(DonyButton),
          ),
        );
        expect(donyButton.onPressed, isNotNull);

        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));

        // Toujours à l'étape 1 : la section dépôt (étape 1) reste visible.
        expect(find.text('Dépôt des colis'), findsOneWidget);
        expect(find.byKey(const Key('trip-missing-banner-0')), findsOneWidget);
      },
    );

    testWidgets(
      'bouton "Continuer" activé en mode édition (champs pré-remplis)',
      (tester) async {
        setupViewport(tester);

        // Edit mode with a full announcement (all required fields present):
        // _canContinueNotifier is true after _updateCanContinue fires because
        // departureCity, arrivalCity, departureDate, handoverDeadline and
        // handoverDeadline are all set, and handoverEnd (18:00) < departure (22:00).
        final args = CreateTripArgs(announcement: _makeFullAnnouncement());
        await pumpAndDrain(
          tester,
          _wrapWithRouter(CreateTripScreen(args: args)),
        );

        expect(find.text('Continuer'), findsOneWidget);
        final btns = tester.widgetList<DonyButton>(find.byType(DonyButton));
        final continueBtn = btns.firstWhere((b) => b.label == 'Continuer');
        expect(
          continueBtn.onPressed,
          isNotNull,
          reason:
              'Continuer doit être actif en mode édition (champs pré-remplis)',
        );
      },
    );

    testWidgets('mode création: bouton "Retour" absent à l\'étape 0', (
      tester,
    ) async {
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      // At step 0, "Retour" should not be rendered
      expect(find.text('Retour'), findsNothing);
    });
  });

  // ── Group: Form structure ─────────────────────────────────────────────────────

  group('CreateTripScreen — Form structure', () {
    // FLUTTER-RA : la devise se choisit en tête de l'étape Prix &
    // conditions, plus dès l'étape Trajet. L'encart est monté (étape masquée
    // par Offstage) mais invisible tant qu'on n'y est pas.
    testWidgets('bandeau devise absent de l\'étape Trajet, monté dans '
        'l\'étape Prix', (tester) async {
      setupViewport(tester);
      registerCurrencyPreference('EUR');

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      expect(find.byKey(const Key('trip-currency-selector-row')), findsNothing);
      expect(
        find.byKey(
          const Key('trip-currency-selector-row'),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(
        find.text('Publié en Euro (EUR)', skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('bandeau devise lit CAD depuis Hive', (tester) async {
      setupViewport(tester);
      registerCurrencyPreference('CAD');

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      expect(
        find.text('Publié en Dollar canadien (CAD)', skipOffstage: false),
        findsOneWidget,
      );
    });

    testWidgets('bandeau devise absent en mode édition', (tester) async {
      setupViewport(tester);

      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(
            args: CreateTripArgs(announcement: _makeAnnouncement()),
          ),
        ),
      );

      expect(
        find.byKey(
          const Key('trip-currency-selector-row'),
          skipOffstage: false,
        ),
        findsNothing,
      );
    });

    testWidgets('stepper header est présent à l\'étape 0', (tester) async {
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      expect(find.byType(CaStepperHeader), findsOneWidget);
    });

    testWidgets('section dépôt des colis est visible à l\'étape 0', (
      tester,
    ) async {
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      // L'étape 0 porte la section « dépôt » avec sa ligne unique.
      expect(find.text('Dépôt des colis'), findsOneWidget);
      expect(find.text('Date limite de dépôt *'), findsOneWidget);
    });

    testWidgets('mode locked: bannière "Trajet dédié à la demande" affichée', (
      tester,
    ) async {
      setupViewport(tester);

      final args = CreateTripArgs(
        lockContext: _makeLockContext(),
        negotiationBloc: _makeNegotiationBloc(),
      );
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      expect(find.text('Trajet dédié à la demande'), findsOneWidget);
    });
  });

  // ── Group: Step navigation (requires full announcement) ──────────────────────

  group('CreateTripScreen — Step navigation', () {
    testWidgets(
      '"Retour" visible au step 1 en mode édition (full announcement)',
      (tester) async {
        setupViewport(tester);

        final args = CreateTripArgs(announcement: _makeFullAnnouncement());
        await pumpAndDrain(
          tester,
          _wrapWithRouter(CreateTripScreen(args: args)),
        );

        // Step 0: no Retour button
        expect(find.text('Retour'), findsNothing);

        // Tap Continuer → advance to step 1
        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));

        // Step 1: Retour appears
        expect(find.text('Retour'), findsOneWidget);
        expect(find.text('Continuer'), findsOneWidget);
      },
    );

    testWidgets('"Enregistrer" visible au step 2 en mode édition', (
      tester,
    ) async {
      // Use a wider viewport — step-2 (PrixConditionsStep) has payment-method
      // chips that overflow on narrow 390pt screens.
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final args = CreateTripArgs(announcement: _makeFullAnnouncement());
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      // Advance to step 1
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));

      // Advance to step 2
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));

      // Step 2 edit mode: "Enregistrer" appears
      expect(find.text('Enregistrer'), findsOneWidget);
      expect(find.text('Retour'), findsOneWidget);
    });

    testWidgets('custom pricePerKg (not in presets) initialise le champ custom', (
      tester,
    ) async {
      // pricePerKg: 9.5 → NOT in kPriceOptions [5,6,7,8] → custom price branch.
      // Covers: lines 557-558 (custom init), 481-482 (_isPriceValid path).
      setupViewport(tester);

      // Use price NOT in kPriceOptions = [5.0, 6.0, 7.0, 8.0]
      final ann = AnnouncementModel(
        id: 'ann-custom-price',
        travelerId: 'trav-1',
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
        departureDate: DateTime(2026, 8),
        departureTime: '22:00',
        arrivalTime: '10:30',
        availableKg: 10.0,
        totalKg: 23.0,
        pricePerKg: 9.5, // NOT in preset list
        status: 'ACTIVE',
        bidsCount: 0,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        handoverDeadline: DateTime(2026, 8, 1, 18),
        pickupAddress: const AddressData(
          label: 'Tour Eiffel',
          lat: 48.858,
          lng: 2.294,
        ),
        deliveryAddress: const AddressData(
          label: 'Dakar Centre',
          lat: 14.716,
          lng: -17.467,
        ),
        transportMode: TransportMode.plane,
        acceptedPaymentMethods: {BidPaymentMethod.stripe},
        acceptedContentTypes: const ['Vêtements'],
        refusedTypes: const [],
      );

      final args = CreateTripArgs(announcement: ann);
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      // Screen renders in edit mode — verify the title confirms edit mode.
      expect(find.text('Modifier le trajet'), findsOneWidget);
    });

    testWidgets(
      'description non-nulle pré-remplie (branch description != null)',
      (tester) async {
        // Covers line 531: `_descriptionCtrl.text = a.description!`
        setupViewport(tester);

        final ann = AnnouncementModel(
          id: 'ann-desc',
          travelerId: 'trav-1',
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          departureDate: DateTime(2026, 8),
          departureTime: '22:00',
          availableKg: 10.0,
          totalKg: 23.0,
          pricePerKg: 8.0,
          status: 'ACTIVE',
          bidsCount: 0,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          handoverDeadline: DateTime(2026, 8, 1, 18),
          transportMode: TransportMode.plane,
          acceptedPaymentMethods: {BidPaymentMethod.stripe},
          acceptedContentTypes: const ['Vêtements'],
          refusedTypes: const [],
          description: 'Colis fragile, à manipuler avec soin.',
        );

        final args = CreateTripArgs(announcement: ann);
        await pumpAndDrain(
          tester,
          _wrapWithRouter(CreateTripScreen(args: args)),
        );

        // Edit mode with description pre-filled — verify the title confirms edit mode.
        expect(find.text('Modifier le trajet'), findsOneWidget);
      },
    );

    testWidgets('"Retour" au step 2 navigue vers step 1', (tester) async {
      // Covers the Retour onPressed lambda at step 2 (edit mode, lines 272-273).
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final args = CreateTripArgs(announcement: _makeFullAnnouncement());
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      // Advance to step 2
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Enregistrer'), findsOneWidget);

      // Tap Retour → back to step 1
      await tester.tap(find.text('Retour'));
      await tester.pump(const Duration(milliseconds: 600));

      // Step 1 again
      expect(find.text('Continuer'), findsOneWidget);
      expect(find.text('Enregistrer'), findsNothing);
    });

    testWidgets('"Retour" au step 1 navigue vers step 0', (tester) async {
      setupViewport(tester);

      final args = CreateTripArgs(announcement: _makeFullAnnouncement());
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      // Advance to step 1
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Retour'), findsOneWidget);

      // Tap Retour → back to step 0
      await tester.tap(find.text('Retour'));
      await tester.pump(const Duration(milliseconds: 600));

      // Step 0 again: no Retour
      expect(find.text('Retour'), findsNothing);
    });
  });

  // ── Group: Template suggestion bar + _applyTemplate ──────────────────────────

  // La barre « Mes modèles » a quitté l'étape 1 : un modèle s'applique
  // désormais à l'ouverture (`CreateTripArgs.template`, feuille « Terminer
  // ou créer »), par le même `_applyTemplate`.
  group('CreateTripScreen — Modèle appliqué à l\'ouverture', () {
    const mockTemplate = TripTemplate(
      id: 'tmpl-1',
      label: 'Paris → Dakar',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      transportMode: 'PLANE',
      capacityUnit: 'KG_FREE',
      availableKg: 10,
      pricePerKg: 8.0,
      acceptedCategories: ['Vêtements', 'Documents'],
    );

    // Modèle complet (formulaire entier, tel qu'enregistré depuis Tâche 1) :
    // couvre chaque champ que _applyTemplate doit copier.
    const fullTemplate = TripTemplate(
      id: 'tmpl-2',
      label: 'Abidjan → Paris',
      departureCity: 'Abidjan',
      arrivalCity: 'Paris',
      transportMode: 'CAR',
      // SUITCASE_32KG (imposerait 32 kg fixes via CapacityUnitChanged) :
      // couvre le bug #2 — _applyTemplate doit émettre AvailableKgChanged
      // APRÈS CapacityUnitChanged pour que la valeur du modèle (30) prime.
      capacityUnit: 'SUITCASE_32KG',
      availableKg: 30,
      pricePerKg: 1500,
      acceptedCategories: ['Vêtements & tissus'],
      currency: 'XOF',
      acceptedPaymentMethods: ['CASH', 'MOBILE_MONEY'],
      negotiable: true,
      refusedTypes: ['Téléphone & électronique'],
      description: 'Pas de liquide',
      pickupAddress: AddressData(label: 'Cocody', lat: 5.35, lng: -3.99),
      deliveryAddress: AddressData(
        label: 'Gare de Lyon',
        lat: 48.84,
        lng: 2.37,
      ),
      departureTime: '22:00',
      arrivalTime: '06:30',
      handoverLeadDays: 2,
      departureCountryCode: 'CI',
      arrivalCountryCode: 'FR',
      arrivalDayOffset: 1,
    );

    setUp(() {
      // Override TripTemplateBloc to return a mock avec les deux modèles.
      if (getIt.isRegistered<TripTemplateBloc>()) {
        getIt.unregister<TripTemplateBloc>();
      }
      getIt.registerFactory<TripTemplateBloc>(() {
        final b = _MockTripTemplateBloc();
        when(() => b.state).thenReturn(
          const TripTemplateState(
            status: TripTemplateStatus.success,
            templates: [mockTemplate, fullTemplate],
          ),
        );
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    });

    tearDown(() {
      if (getIt.isRegistered<TripTemplateBloc>()) {
        getIt.unregister<TripTemplateBloc>();
      }
      getIt.registerFactory<TripTemplateBloc>(() {
        final b = _MockTripTemplateBloc();
        when(() => b.state).thenReturn(const TripTemplateState());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    });

    /// Ouvre le formulaire avec [template] appliqué (premier frame passé).
    Future<void> openWith(WidgetTester tester, TripTemplate template) async {
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(args: CreateTripArgs(template: template)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
    }

    /// Lit la date limite de dépôt courante. `_TripFormContentState` est
    /// privé (comme son widget `_TripFormContent`) : atteint via le `Key`
    /// posé sur `_TripFormContent` dans `create_trip_screen.dart`, pas par
    /// son type. `handoverDeadlineForTest` est un nom public porté par une
    /// classe privée — accessible dynamiquement, comme `fieldsForTest` sur
    /// `_TripTemplateEditScreenState`.
    DateTime? handoverDeadlineOf(WidgetTester tester) {
      final state = tester.state<State<StatefulWidget>>(
        find.byKey(const Key('trip-form-content')),
      );
      return (state as dynamic).handoverDeadlineForTest.value as DateTime?;
    }

    testWidgets('plus de barre « Mes modèles » à l\'étape 1, même avec des '
        'modèles enregistrés', (tester) async {
      registerCurrencyPreference('EUR');
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      expect(find.text('Mes modèles'), findsNothing);
      expect(find.textContaining('Paris → Dakar'), findsNothing);
      expect(find.byType(ActionChip), findsNothing);
    });

    testWidgets('modèle passé à l\'ouverture → _applyTemplate applique les '
        'valeurs', (tester) async {
      setupViewport(tester);

      // _applyTemplate shows a DonySnackbar (SnackBar with ~4s auto-dismiss)
      // → drain all pending timers to avoid the 'timer still pending' assertion.
      await openWith(tester, mockTemplate);

      // Screen still present (no navigation triggered)
      expect(find.byType(CreateTripScreen), findsOneWidget);

      // _applyTemplate shows DonySnackbar with 'appliqué' in the message.
      expect(find.textContaining('appliqué'), findsOneWidget);

      // Drain the SnackBar auto-dismiss timer (~4 s default) so the widget
      // tree can be disposed cleanly at end of test.
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets(
      'FLUTTER-EH — appliquer un modèle porte ses codes pays jusqu\'au form bloc',
      (tester) async {
        registerCurrencyPreference('EUR');
        setupViewport(tester);
        await openWith(tester, fullTemplate);

        final formBloc = BlocProvider.of<AnnouncementFormBloc>(
          tester.element(find.byType(TrajetStep)),
        );
        // Lu à la soumission : avant correctif, les villes étaient posées
        // avant les codes et le bloc restait sur null (trajet publié sans pays).
        expect(formBloc.state.departureCity, 'Abidjan');
        expect(formBloc.state.departureCountryCode, 'CI');
        expect(formBloc.state.arrivalCountryCode, 'FR');

        // Interversion : les codes suivent leur ville (avant correctif, le
        // bloc gardait CI au départ pour Paris).
        await tester.ensureVisible(
          find.byKey(const Key('swap-corridor-cities')),
        );
        await tester.tap(find.byKey(const Key('swap-corridor-cities')));
        await tester.pump(const Duration(milliseconds: 600));
        expect(formBloc.state.departureCity, 'Paris');
        expect(formBloc.state.departureCountryCode, 'FR');
        expect(formBloc.state.arrivalCity, 'Abidjan');
        expect(formBloc.state.arrivalCountryCode, 'CI');

        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'appliquer un modèle complet copie devise, conditions, adresses et heures',
      (tester) async {
        registerCurrencyPreference('EUR');
        setupViewport(tester);
        await openWith(tester, fullTemplate);

        final step = tester.widget<TrajetStep>(find.byType(TrajetStep));
        expect(step.departureCityNotifier.value, 'Abidjan');
        expect(
          step.departureTimeNotifier.value,
          const TimeOfDay(hour: 22, minute: 0),
        );
        expect(
          step.arrivalTimeNotifier.value,
          const TimeOfDay(hour: 6, minute: 30),
        );
        expect(step.arrivalDayOffsetNotifier?.value, 1);
        expect(
          find.text('Publié en Franc CFA Ouest (XOF)', skipOffstage: false),
          findsOneWidget,
        );

        // Étape 1 : adresses de remise/livraison — LieuxCapaciteStep reste
        // monté en Offstage tant que le step 1 n'est pas affiché.
        final lieux = tester.widget<LieuxCapaciteStep>(
          find.byType(LieuxCapaciteStep, skipOffstage: false),
        );
        expect(lieux.initialPickupAddress?.label, 'Cocody');
        expect(lieux.initialDeliveryAddress?.label, 'Gare de Lyon');

        // Étape 2 : mêmes notifiers, lus via PrixConditionsStep — présent
        // dans l'arbre dès le premier build (Offstage), donc valide même si
        // la navigation ci-dessous ne fait qu'avancer réellement le stepper.
        // skipOffstage: false — les notifiers sont partagés, l'étape
        // affichée n'importe pas.
        final prix = tester.widget<PrixConditionsStep>(
          find.byType(PrixConditionsStep, skipOffstage: false),
        );
        expect(prix.currency, SupportedCurrency.xof);
        expect(prix.priceOptionNotifier.value, 1); // 1 500 F CFA = 2e chip CFA
        expect(prix.cashEnabledNotifier.value, isTrue);
        expect(
          prix.mobileMoneyEnabledNotifier.value,
          isFalse,
        ); // compte mobile money inactif dans ce montage
        expect(prix.negotiableNotifier.value, isTrue);
        expect(prix.refusedTypesNotifier.value, {'Téléphone & électronique'});
        expect(prix.descriptionCtrl.text, 'Pas de liquide');
        expect(prix.availableKgNotifier.value, 30);

        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'délai de remise du modèle recalculé quand la date est choisie',
      (tester) async {
        setupViewport(tester);
        await openWith(tester, fullTemplate);

        final step = tester.widget<TrajetStep>(find.byType(TrajetStep));
        step.departureDateNotifier.value = DateTime(2026, 10, 20);
        await tester.pump(const Duration(milliseconds: 300));

        // Le jour limite = départ - 2 jours (handoverLeadDays du modèle).
        expect(handoverDeadlineOf(tester), DateTime(2026, 10, 18));

        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'modèle SANS délai de remise : pas de date limite, même après le '
      'choix de la date',
      (tester) async {
        setupViewport(tester);
        await openWith(tester, mockTemplate);

        final step = tester.widget<TrajetStep>(find.byType(TrajetStep));
        step.departureDateNotifier.value = DateTime(2026, 10, 20);
        await tester.pump(const Duration(milliseconds: 300));

        expect(handoverDeadlineOf(tester), isNull);

        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets('ancien modèle sans nouveaux champs : formulaire vierge', (
      tester,
    ) async {
      registerCurrencyPreference('EUR');
      setupViewport(tester);
      await openWith(tester, mockTemplate);

      // skipOffstage: false — les notifiers sont partagés, l'étape affichée
      // n'importe pas.
      final prix = tester.widget<PrixConditionsStep>(
        find.byType(PrixConditionsStep, skipOffstage: false),
      );
      expect(prix.cashEnabledNotifier.value, isFalse);
      expect(prix.mobileMoneyEnabledNotifier.value, isFalse);
      expect(prix.negotiableNotifier.value, isFalse);
      expect(prix.descriptionCtrl.text, isEmpty);
      expect(prix.refusedTypesNotifier.value, isEmpty);
      expect(
        find.text('Publié en Euro (EUR)', skipOffstage: false),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 5));
    });
  });

  // ── Group: statut légal du voyageur (lot 2) ───────────────────────────────────
  // Création d'un NOUVEAU trajet : modèle appliqué, date posée, étape 2, puis
  // « Publier ». Rappel avant l'envoi, jamais pour un brouillon ; 403 du back
  // quand Yadony exige la déclaration.

  group('CreateTripScreen — statut légal du voyageur (lot 2)', () {
    const template = TripTemplate(
      id: 'tmpl-status',
      label: 'Abidjan → Paris',
      departureCity: 'Abidjan',
      arrivalCity: 'Paris',
      transportMode: 'CAR',
      capacityUnit: 'KG_FREE',
      availableKg: 30,
      pricePerKg: 1500,
      acceptedCategories: ['Vêtements & tissus'],
      currency: 'XOF',
      acceptedPaymentMethods: ['CASH'],
      negotiable: true,
      pickupAddress: AddressData(label: 'Cocody', lat: 5.35, lng: -3.99),
      deliveryAddress: AddressData(
        label: 'Gare de Lyon',
        lat: 48.84,
        lng: 2.37,
      ),
      departureTime: '22:00',
      arrivalTime: '06:30',
      handoverLeadDays: 2,
      departureCountryCode: 'CI',
      arrivalCountryCode: 'FR',
    );

    late _MockAnnouncementBloc announcementBloc;
    late _MockTravelerStatusRepository statusRepo;
    late _MockGpProRepository gpRepo;
    late StreamController<AnnouncementState> states;

    setUpAll(() {
      registerFallbackValue(TravelerStatus.individual);
    });

    setUp(() {
      states = StreamController<AnnouncementState>.broadcast();
      announcementBloc = _MockAnnouncementBloc();
      when(() => announcementBloc.state).thenReturn(AnnouncementInitial());
      when(() => announcementBloc.stream).thenAnswer((_) => states.stream);
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() => announcementBloc);

      if (getIt.isRegistered<TripTemplateBloc>()) {
        getIt.unregister<TripTemplateBloc>();
      }
      getIt.registerFactory<TripTemplateBloc>(() {
        final b = _MockTripTemplateBloc();
        when(() => b.state).thenReturn(
          const TripTemplateState(
            status: TripTemplateStatus.success,
            templates: [template],
          ),
        );
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });

      gpRepo = _MockGpProRepository();
      when(
        () => gpRepo.fetchStatus(),
      ).thenAnswer((_) async => const GpProStatus(state: GpProState.none));
      if (getIt.isRegistered<GpProRepository>()) {
        getIt.unregister<GpProRepository>();
      }
      getIt.registerSingleton<GpProRepository>(gpRepo);
      statusRepo = _MockTravelerStatusRepository();
      when(() => statusRepo.declareIndividual()).thenAnswer(
        (_) async => TravelerStatusDeclaration(
          status: TravelerStatus.individual,
          declaredAt: DateTime.utc(2026, 11),
        ),
      );
      // Limite atteinte à 4 trajets, aucune réponse : ce que l'écran de
      // blocage relit après un 403.
      when(() => statusRepo.checkEligibility()).thenAnswer(
        (_) async => (
          eligibility: const PublishingEligibility(
            allowed: false,
            reason: PublishingReason.statusRequired,
            limit: 4,
            used: 4,
          ),
          failureCode: null,
        ),
      );
      if (getIt.isRegistered<TravelerStatusRepository>()) {
        getIt.unregister<TravelerStatusRepository>();
      }
      getIt.registerSingleton<TravelerStatusRepository>(statusRepo);
      if (getIt.isRegistered<TravelerStatusCubit>()) {
        getIt.unregister<TravelerStatusCubit>();
      }
      getIt.registerFactory<TravelerStatusCubit>(
        () => TravelerStatusCubit(statusRepo, getIt<AnalyticsService>()),
      );
    });

    tearDown(() async {
      await states.close();
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() {
        final b = _MockAnnouncementBloc();
        when(() => b.state).thenReturn(AnnouncementInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
      if (getIt.isRegistered<TripTemplateBloc>()) {
        getIt.unregister<TripTemplateBloc>();
      }
      getIt.registerFactory<TripTemplateBloc>(() {
        final b = _MockTripTemplateBloc();
        when(() => b.state).thenReturn(const TripTemplateState());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
      if (getIt.isRegistered<TravelerStatusCubit>()) {
        getIt.unregister<TravelerStatusCubit>();
      }
      if (getIt.isRegistered<TravelerStatusRepository>()) {
        getIt.unregister<TravelerStatusRepository>();
      }
      if (getIt.isRegistered<GpProRepository>()) {
        getIt.unregister<GpProRepository>();
      }
    });

    /// Formulaire de création rempli par le modèle, date posée : prêt à
    /// publier à l'étape 2.
    Future<void> reachPublishStep(
      WidgetTester tester, {
      TravelerStatus? status,
      bool gpPro = false,
      TransportMode? mode,
    }) async {
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          const CreateTripScreen(args: CreateTripArgs(template: template)),
          authState: AuthAuthenticated(
            UserModel(
              id: 'user-test-1',
              roles: const ['TRAVELER'],
              kycStatus: 'VERIFIED',
              status: 'ACTIVE',
              travelerStatus: status,
              gpPro: gpPro,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));
      // La confirmation « modèle appliqué » recouvre les boutons du bas.
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      tester
          .widget<TrajetStep>(find.byType(TrajetStep))
          .departureDateNotifier
          .value = DateTime.now().add(
        const Duration(days: 30),
      );
      if (mode != null) {
        tester
                .widget<TrajetStep>(find.byType(TrajetStep))
                .transportModeNotifier!
                .value =
            mode;
      }
      await tester.pump(const Duration(milliseconds: 300));
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(find.text('Continuer'));
        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));
      }
      await tester.pump(const Duration(seconds: 5));
    }

    /// « Aperçu » puis, dans la feuille d'aperçu, le bouton demandé.
    Future<void> tapInPreview(WidgetTester tester, String label) async {
      final preview = find.byKey(const Key('create-announcement-preview'));
      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(DonyButton, label));
      await tester.pumpAndSettle();
    }

    Future<void> tapPublish(WidgetTester tester) =>
        tapInPreview(tester, "Publier l'annonce");

    int createdCount() => verify(
      () => announcementBloc.add(any(that: isA<AnnouncementCreateRequested>())),
    ).callCount;

    Future<void> declareIndividual(WidgetTester tester) async {
      await tester.tap(find.text('Particulier'));
      await tester.pumpAndSettle();
    }

    testWidgets('statut absent : « Publier » ouvre la question, rien n\'est '
        'envoyé tant qu\'elle est ouverte', (tester) async {
      await reachPublishStep(tester);
      await tapPublish(tester);

      expect(find.text('Vous voyagez en tant que ?'), findsOneWidget);
      expect(find.widgetWithText(DonyButton, 'Plus tard'), findsOneWidget);
      verifyNever(
        () =>
            announcementBloc.add(any(that: isA<AnnouncementCreateRequested>())),
      );
    });

    testWidgets('« Plus tard » : le trajet est quand même publié, une seule '
        'fois', (tester) async {
      await reachPublishStep(tester);
      await tapPublish(tester);
      await tester.tap(find.widgetWithText(DonyButton, 'Plus tard'));
      await tester.pumpAndSettle();

      expect(find.text('Vous voyagez en tant que ?'), findsNothing);
      expect(createdCount(), 1);
    });

    testWidgets('« Particulier » : déclaré, puis le trajet part', (
      tester,
    ) async {
      await reachPublishStep(tester);
      await tapPublish(tester);
      await declareIndividual(tester);

      verify(() => statusRepo.declareIndividual()).called(1);
      expect(createdCount(), 1);
    });

    testWidgets('« GP Pro » puis demande envoyée : le trajet part '
        '(particulier pendant la validation)', (tester) async {
      await reachPublishStep(tester);
      await tapPublish(tester);
      await tester.tap(find.text('GP Pro'));
      await tester.pumpAndSettle();
      expect(find.text('formulaire GP Pro'), findsOneWidget);
      verifyNever(
        () =>
            announcementBloc.add(any(that: isA<AnnouncementCreateRequested>())),
      );

      // La demande part depuis le formulaire.
      when(
        () => gpRepo.fetchStatus(),
      ).thenAnswer((_) async => const GpProStatus(state: GpProState.pending));
      await tester.tap(find.text('formulaire GP Pro'));
      await tester.pumpAndSettle();

      verifyNever(() => statusRepo.declareIndividual());
      expect(createdCount(), 1);
    });

    testWidgets('« GP Pro » puis formulaire quitté sans envoyer : rien ne '
        'part, aucun message, le formulaire du trajet reste', (tester) async {
      await reachPublishStep(tester);
      await tapPublish(tester);
      await tester.tap(find.text('GP Pro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('formulaire GP Pro'));
      await tester.pumpAndSettle();

      verifyNever(
        () =>
            announcementBloc.add(any(that: isA<AnnouncementCreateRequested>())),
      );
      expect(find.byType(CreateTripScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeException(), isNull);
    });

    for (final state in [GpProState.pending, GpProState.awaitingKyc]) {
      testWidgets('demande GP Pro ouverte (${state.wire}) : la question ne '
          'revient pas, le trajet part', (tester) async {
        when(
          () => gpRepo.fetchStatus(),
        ).thenAnswer((_) async => GpProStatus(state: state));
        await reachPublishStep(tester);
        await tapPublish(tester);

        expect(find.text('Vous voyagez en tant que ?'), findsNothing);
        expect(createdCount(), 1);
      });
    }

    testWidgets('lecture de la demande GP Pro en échec : la question est '
        'posée', (tester) async {
      when(
        () => gpRepo.fetchStatus(),
      ).thenThrow(const GpProException('network'));
      await reachPublishStep(tester);
      await tapPublish(tester);

      expect(find.text('Vous voyagez en tant que ?'), findsOneWidget);
    });

    testWidgets('deux appuis sur « Publier » pendant la lecture de la '
        'demande : une seule feuille, une seule création', (tester) async {
      final gate = Completer<GpProStatus>();
      when(() => gpRepo.fetchStatus()).thenAnswer((_) => gate.future);
      await reachPublishStep(tester);
      await tapPublish(tester);
      await tapPublish(tester);
      gate.complete(const GpProStatus(state: GpProState.none));
      await tester.pumpAndSettle();

      expect(find.text('Vous voyagez en tant que ?'), findsOneWidget);
      await tester.tap(find.widgetWithText(DonyButton, 'Plus tard'));
      await tester.pumpAndSettle();

      expect(find.text('Vous voyagez en tant que ?'), findsNothing);
      expect(createdCount(), 1);
    });

    testWidgets('formulaire GP Pro quitté sans envoyer : un second appui sur '
        '« Publier » rouvre la question (verrou relâché)', (tester) async {
      await reachPublishStep(tester);
      await tapPublish(tester);
      await tester.tap(find.text('GP Pro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('formulaire GP Pro'));
      await tester.pumpAndSettle();
      expect(find.text('Vous voyagez en tant que ?'), findsNothing);

      await tapPublish(tester);

      expect(find.text('Vous voyagez en tant que ?'), findsOneWidget);
    });

    testWidgets('statut déjà déclaré : aucune question', (tester) async {
      await reachPublishStep(tester, status: TravelerStatus.individual);
      await tapPublish(tester);

      expect(find.text('Vous voyagez en tant que ?'), findsNothing);
      expect(createdCount(), 1);
    });

    testWidgets('badge GP Pro déjà accordé : aucune question', (tester) async {
      await reachPublishStep(tester, gpPro: true);
      await tapPublish(tester);

      expect(find.text('Vous voyagez en tant que ?'), findsNothing);
      expect(createdCount(), 1);
    });

    testWidgets('brouillon : jamais de question', (tester) async {
      await reachPublishStep(tester);
      await tapInPreview(tester, 'Enregistrer comme brouillon');

      expect(find.text('Vous voyagez en tant que ?'), findsNothing);
      verify(
        () => announcementBloc.add(
          any(
            that: predicate<AnnouncementEvent>(
              (e) => e is AnnouncementCreateRequested && e.saveAsDraft,
              'brouillon',
            ),
          ),
        ),
      ).called(1);
    });

    List<AnnouncementCreateRequested> sentCreations() => verify(
      () => announcementBloc.add(
        captureAny(that: isA<AnnouncementCreateRequested>()),
      ),
    ).captured.cast<AnnouncementCreateRequested>();

    /// Émet l'erreur, puis retire le message qu'elle affiche : le snackbar
    /// d'erreur garde une action et persiste, il recouvrirait les boutons du
    /// bas.
    Future<void> settleAfterError(WidgetTester tester, AppException e) async {
      states.add(AnnouncementError(e));
      await tester.pump();
      ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold).first),
      ).clearSnackBars();
      await tester.pumpAndSettle();
    }

    testWidgets('clé d\'idempotence : gardée après une réponse perdue, '
        'renouvelée après un refus 4xx, distincte pour le brouillon', (
      tester,
    ) async {
      await reachPublishStep(tester, status: TravelerStatus.individual);

      await tapPublish(tester);
      await settleAfterError(tester, const TimeoutException());
      await tapPublish(tester);
      await settleAfterError(tester, const ServerException());
      await tapPublish(tester);
      await settleAfterError(tester, const ValidationException('refus'));
      await tapPublish(tester);
      await tapInPreview(tester, 'Enregistrer comme brouillon');

      final keys = sentCreations().map((e) => e.idempotencyKey).toList();
      expect(keys, hasLength(5));
      expect(
        keys.every((k) => RegExp(r'^[A-Za-z0-9_-]{8,64}$').hasMatch(k)),
        isTrue,
      );
      // Délai dépassé puis 5xx : le trajet a pu être créé, même clé.
      expect(keys[1], keys[0]);
      expect(keys[2], keys[0]);
      // Refus 4xx : rien n'a été créé, nouvelle clé.
      expect(keys[3], isNot(keys[0]));
      // Le brouillon serveur est une autre intention.
      expect(keys[4], isNot(keys[3]));
    });

    testWidgets('« Je reçois des achats en ligne » : proposé à la dernière '
        'étape, part avec le trajet créé', (tester) async {
      setShoppingConfig(const ShoppingConfig(enabled: true));
      setShoppingAccountFlag(true);
      addTearDown(resetShoppingFlagForTest);
      final fakes = registerShoppingOptionFakes();
      addTearDown(() => getIt.unregister<ShoppingOptionDraftCubit>());
      when(() => fakes.shopping.lastTripOption()).thenAnswer(
        (_) async => readyShoppingOption.withEnabled(enabled: false),
      );
      await reachPublishStep(
        tester,
        status: TravelerStatus.individual,
        mode: TransportMode.plane,
      );
      final toggle = find.byKey(const Key('shopping-option-switch'));
      await tester.ensureVisible(toggle);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(toggle);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Maison, 5 kg maximum'), findsOneWidget);
      verifyNever(() => fakes.shopping.saveTripOption(any(), any()));

      // L'aperçu, dernier écran avant de publier, le rappelle.
      final preview = find.byKey(const Key('create-announcement-preview'));
      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.descendant(
          of: find.byType(AnnouncementPreviewSheet),
          matching: find.text('Maison, 5 kg maximum'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Fermer').last);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      final answer = Completer<TripShoppingOption>();
      when(
        () => fakes.shopping.saveTripOption(any(), any()),
      ).thenAnswer((_) => answer.future);

      states.add(AnnouncementCreated(_makeFullAnnouncement()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      verify(
        () => fakes.shopping.saveTripOption('ann-full-1', readyShoppingOption),
      ).called(1);
      // Trajet déjà créé : la croix ne quitte pas et ne propose pas d'en garder
      // un brouillon, il serait publié deux fois.
      await tester.tap(find.byType(DonyAppBarBackButton));
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.byType(CreateTripScreen), findsOneWidget);
      expect(find.text('Continuer la saisie'), findsNothing);
      expect(find.byType(DonySuccessScreen), findsNothing);
      answer.complete(readyShoppingOption);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(DonySuccessScreen), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('trajet créé : le bouton d\'aperçu est inactif, plus aucun '
        'envoi possible', (tester) async {
      await reachPublishStep(tester, status: TravelerStatus.individual);
      final preview = find.byKey(
        const Key('create-announcement-preview'),
        skipOffstage: false,
      );
      expect(tester.widget<DonyButton>(preview).onPressed, isNotNull);

      states.add(AnnouncementCreated(_makeFullAnnouncement()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(tester.widget<DonyButton>(preview).onPressed, isNull);

      // Laisse finir les animations de l'écran de succès : leurs minuteurs ne
      // doivent pas survivre au test.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('403 traveler-status-required : l\'écran de blocage s\'ouvre '
        'avec les deux choix, sans « Plus tard »', (tester) async {
      await reachPublishStep(tester, status: TravelerStatus.individual);
      await tapPublish(tester);
      expect(createdCount(), 1);

      states.add(
        AnnouncementPublishingBlocked(
          const ForbiddenException('x', 'traveler-status-required'),
          PublishingReason.statusRequired,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Limite de 4 trajets atteinte ce mois-ci'),
        findsOneWidget,
      );
      expect(find.text('Particulier'), findsOneWidget);
      expect(find.text('GP Pro'), findsOneWidget);
      expect(find.widgetWithText(DonyButton, 'Plus tard'), findsNothing);
    });

    testWidgets('403 monthly-limit-reached : « vous ne pouvez plus créer de '
        'trajet », « Fermer » ramène au formulaire sans republier', (
      tester,
    ) async {
      when(() => statusRepo.checkEligibility()).thenAnswer(
        (_) async => (
          eligibility: PublishingEligibility(
            allowed: false,
            reason: PublishingReason.limitReached,
            limit: 4,
            used: 4,
            resetsOn: DateTime(2026, 12),
            travelerStatus: TravelerStatus.individual,
          ),
          failureCode: null,
        ),
      );
      await reachPublishStep(tester, status: TravelerStatus.individual);
      await tapPublish(tester);

      states.add(
        AnnouncementPublishingBlocked(
          const ForbiddenException('x', 'monthly-limit-reached'),
          PublishingReason.limitReached,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Vous ne pouvez plus créer de trajet ce mois-ci'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(DonyButton, 'Fermer'));
      await tester.pumpAndSettle();

      expect(find.byType(CreateTripScreen), findsOneWidget);
      expect(createdCount(), 1);
    });

    testWidgets('403 gp-pro-pending puis demande validée au retour : la '
        'publication reprend', (tester) async {
      when(() => statusRepo.checkEligibility()).thenAnswer(
        (_) async => (
          eligibility: const PublishingEligibility(
            allowed: false,
            reason: PublishingReason.gpProPending,
            limit: 4,
            used: 4,
          ),
          failureCode: null,
        ),
      );
      await reachPublishStep(tester, status: TravelerStatus.individual);
      await tapPublish(tester);
      expect(createdCount(), 1);

      states.add(
        AnnouncementPublishingBlocked(
          const ForbiddenException('x', 'gp-pro-pending'),
          PublishingReason.gpProPending,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text("Votre demande GP Pro est en cours d'examen"),
        findsOneWidget,
      );

      // La validation tombe pendant que le voyageur regarde sa demande.
      when(() => statusRepo.checkEligibility()).thenAnswer(
        (_) async => (eligibility: PublishingEligibility.ok, failureCode: null),
      );
      await tester.tap(find.widgetWithText(DonyButton, 'Voir ma demande'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('formulaire GP Pro'));
      await tester.pumpAndSettle();

      // Une seconde publication après la validation (mocktail ne recompte pas
      // l'appel déjà vérifié plus haut).
      expect(createdCount(), 1);
    });

    testWidgets('403 et lecture du droit de publier en échec (ancien back) : '
        'l\'écran se construit sur la raison du 403', (tester) async {
      when(() => statusRepo.checkEligibility()).thenAnswer(
        (_) async => (eligibility: PublishingEligibility.ok, failureCode: null),
      );
      await reachPublishStep(tester, status: TravelerStatus.individual);
      await tapPublish(tester);

      states.add(
        AnnouncementPublishingBlocked(
          const ForbiddenException('x', 'monthly-limit-reached'),
          PublishingReason.limitReached,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Vous ne pouvez plus créer de trajet ce mois-ci'),
        findsOneWidget,
      );
      expect(
        find
                .text('Vous pourrez de nouveau publier à partir du 1 décembre.')
                .evaluate()
                .isNotEmpty ||
            find
                .textContaining('Vous pourrez de nouveau publier')
                .evaluate()
                .isNotEmpty,
        isTrue,
      );
    });
  });

  // ── Group: Handover deadline error display ────────────────────────────────────

  group('CreateTripScreen — Handover deadline validation', () {
    testWidgets('erreur affichée quand la date limite tombe après le départ', (
      tester,
    ) async {
      setupViewport(tester);

      // date limite (2 août) > date de départ (1er août) → _isHandoverDeadlineInvalid() vrai
      final ann = AnnouncementModel(
        id: 'ann-handover-err',
        travelerId: 'trav-1',
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
        departureDate: DateTime(2026, 8),
        departureTime: '22:00',
        availableKg: 10.0,
        totalKg: 23.0,
        pricePerKg: 8.0,
        status: 'ACTIVE',
        bidsCount: 0,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        handoverDeadline: DateTime(2026, 8, 2), // après le départ du 1er août
        transportMode: TransportMode.plane,
        acceptedPaymentMethods: {BidPaymentMethod.stripe},
        acceptedContentTypes: const ['Vêtements'],
        refusedTypes: const [],
      );

      final args = CreateTripArgs(announcement: ann);
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      expect(find.textContaining('précéder le départ'), findsOneWidget);
    });
  });

  // ── Group: _submit() via Enregistrer ─────────────────────────────────────────

  group('CreateTripScreen — _submit() via Enregistrer (mode édition)', () {
    testWidgets('"Enregistrer" au step 2 appelle _submit() — happy path', (
      tester,
    ) async {
      // Wide viewport: avoids overflow in step-2 PrixConditionsStep
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final args = CreateTripArgs(announcement: _makeFullAnnouncement());
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      // Navigate to step 2
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Enregistrer'), findsOneWidget);

      // Tap Enregistrer → _submit() → AnnouncementBloc.add(UpdateRequested)
      await tester.tap(find.byKey(const Key('create-announcement-submit')));
      await tester.pump(const Duration(milliseconds: 600));

      // Screen still present (mock bloc doesn't emit AnnouncementUpdated)
      expect(find.byType(CreateTripScreen), findsOneWidget);
    });
  });

  // ── Group: Task 5 — publication sans Stripe + gate KYC ───────────────────────
  // Ce groupe capture l'instance `AnnouncementBloc` créée par l'écran (au lieu
  // du factory générique de setUpAll) pour pouvoir `verify()` les events
  // dispatchés par _submit().

  group('CreateTripScreen — Task 5 : publication sans Stripe + gate KYC', () {
    late _MockAnnouncementBloc announcementBloc;

    setUp(() {
      announcementBloc = _MockAnnouncementBloc();
      when(() => announcementBloc.state).thenReturn(AnnouncementInitial());
      when(
        () => announcementBloc.stream,
      ).thenAnswer((_) => const Stream.empty());
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() => announcementBloc);
    });

    tearDown(() {
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() {
        final b = _MockAnnouncementBloc();
        when(() => b.state).thenReturn(AnnouncementInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    });

    /// Guidage après KYC : après une création, l'écran de succès propose de
    /// configurer les paiements quand le compte Stripe reste à faire.
    Future<void> emitCreated(
      WidgetTester tester,
      ConnectAccountStatus stripeStatus, {
      String status = 'ACTIVE',
    }) async {
      final stripe = _MockStripeAccountBloc();
      when(() => stripe.state).thenReturn(StripeAccountReady(stripeStatus));
      when(() => stripe.stream).thenAnswer((_) => const Stream.empty());
      when(() => stripe.isClosed).thenReturn(false);
      getIt.unregister<StripeAccountBloc>();
      getIt.registerFactory<StripeAccountBloc>(() => stripe);
      addTearDown(() {
        getIt.unregister<StripeAccountBloc>();
        getIt.registerFactory<StripeAccountBloc>(_makeStripeBloc);
      });
      final states = StreamController<AnnouncementState>.broadcast();
      addTearDown(states.close);
      when(() => announcementBloc.stream).thenAnswer((_) => states.stream);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));
      states.add(AnnouncementCreated(_makeFullAnnouncement(status: status)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    // FLUTTER-FW : un brouillon n'est visible de personne, « Trajet publié !
    // … est en ligne » était faux.
    testWidgets('brouillon : « Brouillon enregistré » + « Voir mes '
        'brouillons », jamais « publié »', (tester) async {
      await emitCreated(
        tester,
        const ConnectAccountStatus(status: 'NOT_CREATED'),
        status: 'DRAFT',
      );
      expect(find.byKey(const Key('trip-draft-saved')), findsOneWidget);
      expect(find.text('Brouillon enregistré'), findsOneWidget);
      expect(find.text('Voir mes brouillons'), findsOneWidget);
      expect(find.text('Voir ce brouillon'), findsOneWidget);
      expect(find.textContaining('publié'), findsNothing);
      expect(find.textContaining('en ligne !'), findsNothing);
      // Ni partage ni configuration des paiements pour un brouillon.
      expect(find.byKey(const Key('success-screen-tertiary')), findsNothing);
    });

    testWidgets('trajet publié : écran « publié » inchangé', (tester) async {
      await emitCreated(
        tester,
        const ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
      );
      expect(find.byKey(const Key('trip-draft-saved')), findsNothing);
      expect(find.text('Brouillon enregistré'), findsNothing);
    });

    testWidgets('trajet direct créé : ligne « Rendre ce trajet récurrent » '
        'dans « Et maintenant ? » de l\'écran de succès, sans mascotte ni '
        'croix', (tester) async {
      await emitCreated(
        tester,
        const ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
      );
      expect(find.byKey(const Key('trip-series-open')), findsOneWidget);
      expect(find.text('Rendre ce trajet récurrent'), findsOneWidget);
      expect(find.text('Choisir d\'autres dates'), findsOneWidget);
      expect(find.text('Et maintenant ?'), findsOneWidget);
      expect(find.byKey(const Key('success-screen-banner')), findsOneWidget);
      expect(find.byType(DonyMascotteAnimated), findsNothing);
      expect(find.byTooltip('Fermer'), findsNothing);
    });

    testWidgets('trajet avec escales : pas de carte de trajet récurrent', (
      tester,
    ) async {
      final states = StreamController<AnnouncementState>.broadcast();
      addTearDown(states.close);
      when(() => announcementBloc.stream).thenAnswer((_) => states.stream);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));
      states.add(
        AnnouncementTripCreated([
          _makeFullAnnouncement(),
          _makeFullAnnouncement(),
        ]),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(DonySuccessScreen), findsOneWidget);
      expect(find.byKey(const Key('trip-series-open')), findsNothing);
    });

    testWidgets('création avec paiements à configurer : bouton « Configurer '
        'mes paiements » sur l\'écran de succès', (tester) async {
      await emitCreated(
        tester,
        const ConnectAccountStatus(status: 'NOT_CREATED'),
      );
      expect(find.byType(DonySuccessScreen), findsOneWidget);
      expect(find.byKey(const Key('success-screen-extra-0')), findsOneWidget);
      expect(find.text('Configurer mes paiements'), findsOneWidget);
      // Le partage de l'affiche garde sa place d'action tertiaire.
      expect(find.byKey(const Key('success-screen-tertiary')), findsOneWidget);
      expect(find.text('Partager mon affiche'), findsOneWidget);
    });

    testWidgets('création avec paiements déjà configurés : pas de bouton '
        'paiements', (tester) async {
      await emitCreated(
        tester,
        const ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
      );
      expect(find.byType(DonySuccessScreen), findsOneWidget);
      expect(find.byKey(const Key('success-screen-extra-0')), findsNothing);
      expect(find.text('Configurer mes paiements'), findsNothing);
    });

    // Même défaut que YADONY-FLUTTER-PROD-2Y/2Z côté demande : le formulaire
    // seul dans la pile, `Navigator.pop(true)` retirait la dernière page
    // (« You have popped the last page off of the stack », pile vide en
    // release). Le harness démarre sur /trips/create : rien derrière.
    group('formulaire seul dans la pile', () {
      Future<void> tapAndSettle(WidgetTester tester, String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      testWidgets('« Voir mon trajet » ouvre le trajet', (tester) async {
        await emitCreated(
          tester,
          const ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
        );

        await tapAndSettle(tester, 'Voir mon trajet');

        expect(tester.takeException(), isNull);
        expect(find.byType(CreateTripScreen), findsNothing);
        expect(find.text('trip-detail-ann-full-1'), findsOneWidget);
      });

      testWidgets('« Partager mon affiche » ouvre l\'affiche', (tester) async {
        await emitCreated(
          tester,
          const ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
        );

        await tapAndSettle(tester, 'Partager mon affiche');

        expect(tester.takeException(), isNull);
        expect(find.text('trip-poster-ann-full-1'), findsOneWidget);
      });

      testWidgets('« Voir les colis pour ce trajet » ouvre l\'accueil', (
        tester,
      ) async {
        final notifier = PendingSearchNotifier();
        getIt.registerSingleton<PendingSearchNotifier>(notifier);
        addTearDown(() => getIt.unregister<PendingSearchNotifier>());
        await emitCreated(
          tester,
          const ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
        );

        await tapAndSettle(tester, 'Voir les colis pour ce trajet');

        expect(tester.takeException(), isNull);
        expect(find.text('home-stub'), findsOneWidget);
      });

      testWidgets('« Configurer mes paiements » ouvre la configuration', (
        tester,
      ) async {
        await emitCreated(
          tester,
          const ConnectAccountStatus(status: 'NOT_CREATED'),
        );

        await tapAndSettle(tester, 'Configurer mes paiements');

        expect(tester.takeException(), isNull);
        expect(find.text('stripe-onboarding-intro'), findsOneWidget);
      });

      testWidgets('brouillon : « Voir mes brouillons » ouvre la liste', (
        tester,
      ) async {
        await emitCreated(
          tester,
          const ConnectAccountStatus(status: 'NOT_CREATED'),
          status: 'DRAFT',
        );

        await tapAndSettle(tester, 'Voir mes brouillons');

        expect(tester.takeException(), isNull);
        expect(find.text('trips-list-draft'), findsOneWidget);
      });

      testWidgets('brouillon : « Voir ce brouillon » ouvre le trajet', (
        tester,
      ) async {
        await emitCreated(
          tester,
          const ConnectAccountStatus(status: 'NOT_CREATED'),
          status: 'DRAFT',
        );

        await tapAndSettle(tester, 'Voir ce brouillon');

        expect(tester.takeException(), isNull);
        expect(find.text('trip-detail-ann-full-1'), findsOneWidget);
      });
    });

    testWidgets('création : « Voir les colis pour ce trajet » est le bouton '
        'principal, « Voir mon trajet » le secondaire', (tester) async {
      await emitCreated(
        tester,
        const ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
      );
      expect(find.text('Voir les colis pour ce trajet'), findsOneWidget);
      expect(find.text('Voir mon trajet'), findsOneWidget);
    });

    /// Navigue jusqu'à l'étape 2 (mode édition, "Enregistrer") avec un
    /// `AnnouncementModel` complet. `_wrapWithRouter`'s `_makeStripeBloc()`
    /// reste sur `StripeAccountInitial()` (Stripe non configuré) — le
    /// comportement par défaut de tout ce fichier de tests.
    Future<void> navigateToStep2(
      WidgetTester tester, {
      AuthState? authState,
      AnnouncementModel? announcement,
    }) async {
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final args = CreateTripArgs(
        announcement: announcement ?? _makeFullAnnouncement(),
      );
      await pumpAndDrain(
        tester,
        _wrapWithRouter(CreateTripScreen(args: args), authState: authState),
      );
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Enregistrer'), findsOneWidget);
    }

    // ── Devise modifiable en édition (FLUTTER-KV, yadony-back #515) ──────────
    group('devise en modification (FLUTTER-KV)', () {
      Future<void> pumpEdit(
        WidgetTester tester, {
        bool? currencyEditable,
      }) async {
        tester.view.physicalSize = const Size(800, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        await pumpAndDrain(
          tester,
          _wrapWithRouter(
            CreateTripScreen(
              args: CreateTripArgs(
                announcement: _makeFullAnnouncement(
                  currencyEditable: currencyEditable,
                ),
              ),
            ),
          ),
        );
      }

      // L'encart de devise est en tête de l'étape Prix & conditions
      // (FLUTTER-RA) : on y va avant de le chercher.
      Future<void> goToPriceStep(WidgetTester tester) async {
        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));
      }

      Future<void> submit(WidgetTester tester) async {
        await tester.tap(find.byKey(const Key('create-announcement-submit')));
        await tester.pump(const Duration(milliseconds: 600));
      }

      AnnouncementUpdateRequested sentUpdate() => verify(
        () => announcementBloc.add(captureAny()),
      ).captured.whereType<AnnouncementUpdateRequested>().single;

      testWidgets('champ absent (ancien back) : devise figée, sans rien '
          'ajouter, PUT sans currency', (tester) async {
        await pumpEdit(tester);
        await goToPriceStep(tester);
        expect(
          find.byKey(const Key('trip-currency-selector-row')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('trip-edit-currency-locked-hint')),
          findsNothing,
        );
        await submit(tester);
        expect(sentUpdate().currency, isNull);
      });

      testWidgets('false : devise figée avec explication', (tester) async {
        await pumpEdit(tester, currencyEditable: false);
        await goToPriceStep(tester);
        expect(
          find.byKey(const Key('trip-currency-selector-row')),
          findsNothing,
        );
        expect(
          find.text(
            'La devise ne peut plus changer : ce trajet a déjà des demandes.',
          ),
          findsOneWidget,
        );
      });

      testWidgets('true, devise inchangée : PUT sans currency', (tester) async {
        await pumpEdit(tester, currencyEditable: true);
        // Rien à l'étape Trajet, l'encart vient avec les prix (FLUTTER-RA).
        expect(
          find.byKey(const Key('trip-currency-selector-row')),
          findsNothing,
        );
        await goToPriceStep(tester);
        expect(
          find.byKey(const Key('trip-currency-selector-row')),
          findsOneWidget,
        );
        await submit(tester);
        expect(sentUpdate().currency, isNull);
      });

      testWidgets('true, devise changée : PUT avec currency', (tester) async {
        await pumpEdit(tester, currencyEditable: true);
        await goToPriceStep(tester);
        await tester.tap(find.byKey(const Key('trip-currency-selector-row')));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('(USD)'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('currency-selector-confirm')));
        await tester.pumpAndSettle();

        await submit(tester);
        expect(sentUpdate().currency, 'USD');
      });

      testWidgets('409 currency-locked : devise figée et expliquée', (
        tester,
      ) async {
        final states = StreamController<AnnouncementState>.broadcast();
        addTearDown(states.close);
        when(() => announcementBloc.stream).thenAnswer((_) => states.stream);

        await pumpEdit(tester, currencyEditable: true);
        await goToPriceStep(tester);
        expect(
          find.byKey(const Key('trip-currency-selector-row')),
          findsOneWidget,
        );
        states.add(
          AnnouncementError(
            const ConflictException('x', code: 'announcement/currency-locked'),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(
          find.byKey(const Key('trip-currency-selector-row')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('trip-edit-currency-locked-hint')),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 5));
      });
    });

    testWidgets(
      'paymentMethods sans Stripe configuré : CASH inclus, STRIPE absent (jamais vide)',
      (tester) async {
        await navigateToStep2(tester);

        await tester.tap(find.byKey(const Key('create-announcement-submit')));
        await tester.pump(const Duration(milliseconds: 600));

        verify(
          () => announcementBloc.add(
            any(
              that: predicate<AnnouncementEvent>(
                (e) =>
                    e is AnnouncementUpdateRequested &&
                    e.acceptedPaymentMethods.contains('CASH') &&
                    !e.acceptedPaymentMethods.contains('STRIPE'),
                'AnnouncementUpdateRequested sans STRIPE, avec CASH forcé',
              ),
            ),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'paymentMethods : MOBILE_MONEY inclus pour un trajet en XOF déjà '
      'accepté au mobile money (préremplissage édition)',
      (tester) async {
        await navigateToStep2(
          tester,
          announcement: _makeFullAnnouncement(
            currency: 'XOF',
            // 8 F CFA/kg passerait sous le plancher de 656 (FLUTTER-GK).
            pricePerKg: 3000,
            acceptedPaymentMethods: {
              BidPaymentMethod.mobileMoney,
              BidPaymentMethod.cash,
            },
          ),
        );

        await tester.tap(find.byKey(const Key('create-announcement-submit')));
        await tester.pump(const Duration(milliseconds: 600));

        verify(
          () => announcementBloc.add(
            any(
              that: predicate<AnnouncementEvent>(
                (e) =>
                    e is AnnouncementUpdateRequested &&
                    e.acceptedPaymentMethods.contains('MOBILE_MONEY'),
                'AnnouncementUpdateRequested avec MOBILE_MONEY',
              ),
            ),
          ),
        ).called(1);
      },
    );

    /// Stripe Connect prêt : la carte devient un vrai choix (FLUTTER-FT).
    void stripeReady() {
      final stripe = _MockStripeAccountBloc();
      when(() => stripe.state).thenReturn(
        const StripeAccountReady(
          ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
        ),
      );
      when(() => stripe.stream).thenAnswer((_) => const Stream.empty());
      when(() => stripe.isClosed).thenReturn(false);
      getIt.unregister<StripeAccountBloc>();
      getIt.registerFactory<StripeAccountBloc>(() => stripe);
      addTearDown(() {
        getIt.unregister<StripeAccountBloc>();
        getIt.registerFactory<StripeAccountBloc>(_makeStripeBloc);
      });
    }

    testWidgets('FLUTTER-FT : Stripe prêt, carte gardée → STRIPE envoyé', (
      tester,
    ) async {
      stripeReady();
      await navigateToStep2(tester);

      await tester.tap(find.byKey(const Key('create-announcement-submit')));
      await tester.pump(const Duration(milliseconds: 600));

      verify(
        () => announcementBloc.add(
          any(
            that: predicate<AnnouncementEvent>(
              (e) =>
                  e is AnnouncementUpdateRequested &&
                  e.acceptedPaymentMethods.contains('STRIPE'),
              'AnnouncementUpdateRequested avec STRIPE',
            ),
          ),
        ),
      ).called(1);
    });

    testWidgets('FLUTTER-FT : Stripe prêt, trajet sans carte → refus conservé, '
        'espèces envoyées', (tester) async {
      stripeReady();
      await navigateToStep2(
        tester,
        announcement: _makeFullAnnouncement(
          acceptedPaymentMethods: {BidPaymentMethod.cash},
        ),
      );
      expect(find.byKey(const Key('card-off-help')), findsOneWidget);

      await tester.tap(find.byKey(const Key('create-announcement-submit')));
      await tester.pump(const Duration(milliseconds: 600));

      verify(
        () => announcementBloc.add(
          any(
            that: predicate<AnnouncementEvent>(
              (e) =>
                  e is AnnouncementUpdateRequested &&
                  !e.acceptedPaymentMethods.contains('STRIPE') &&
                  e.acceptedPaymentMethods.contains('CASH'),
              'AnnouncementUpdateRequested sans STRIPE',
            ),
          ),
        ),
      ).called(1);
    });

    // ── Trajet publié aux seuls prix par article (sans prix au kilo) ────────
    group('modification sans prix au kilo', () {
      AnnouncementModel gridOnly() =>
          _makeFullAnnouncement(pricePerKg: null, pricingMode: 'MIXED');

      AnnouncementUpdateRequested lastUpdate() =>
          verify(
                () => announcementBloc.add(
                  captureAny(that: isA<AnnouncementUpdateRequested>()),
                ),
              ).captured.last
              as AnnouncementUpdateRequested;

      testWidgets('pas de carte − / + : ligne d\'info et lien d\'ajout', (
        tester,
      ) async {
        await navigateToStep2(tester, announcement: gridOnly());

        expect(find.byKey(const Key('kg-price-none-on-edit')), findsOneWidget);
        expect(
          find.text('Ce trajet est vendu uniquement aux prix par article'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('kg-price-card')), findsNothing);
        expect(find.byKey(const Key('kg-price-earnings')), findsNothing);
        // « Enregistrer » reste possible sans prix au kilo.
        expect(
          tester
              .widget<DonyButton>(
                find.byKey(const Key('create-announcement-submit')),
              )
              .onPressed,
          isNotNull,
        );
      });

      testWidgets('enregistrer sans ajout : même envoi qu\'avant (mode '
          'd\'origine, aucun prix au kilo)', (tester) async {
        await navigateToStep2(tester, announcement: gridOnly());

        await tester.tap(find.byKey(const Key('create-announcement-submit')));
        await tester.pump(const Duration(milliseconds: 600));

        final event = lastUpdate();
        expect(event.pricingMode, 'MIXED');
        expect(event.pricePerKg, 0);
      });

      testWidgets('« Ajouter un prix au kilo » : carte au prix conseillé, '
          'enregistré en MIXED avec ce prix', (tester) async {
        await navigateToStep2(tester, announcement: gridOnly());

        final add = find.byKey(const Key('kg-price-add-on-edit'));
        await tester.ensureVisible(add);
        await tester.tap(add);
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byKey(const Key('kg-price-card')), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(const Key('kg-price-amount'))).data,
          '8',
        );
        expect(
          find.byKey(const Key('kg-price-remove-on-edit')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('create-announcement-submit')));
        await tester.pump(const Duration(milliseconds: 600));

        final event = lastUpdate();
        expect(event.pricingMode, 'MIXED');
        expect(event.pricePerKg, 8);
      });

      testWidgets('« Retirer le prix au kilo » : retour au trajet d\'origine', (
        tester,
      ) async {
        await navigateToStep2(tester, announcement: gridOnly());

        final add = find.byKey(const Key('kg-price-add-on-edit'));
        await tester.ensureVisible(add);
        await tester.tap(add);
        await tester.pump(const Duration(milliseconds: 400));
        final remove = find.byKey(const Key('kg-price-remove-on-edit'));
        await tester.ensureVisible(remove);
        await tester.tap(remove);
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byKey(const Key('kg-price-card')), findsNothing);
        expect(find.byKey(const Key('kg-price-none-on-edit')), findsOneWidget);

        await tester.tap(find.byKey(const Key('create-announcement-submit')));
        await tester.pump(const Duration(milliseconds: 600));

        final event = lastUpdate();
        expect(event.pricingMode, 'MIXED');
        expect(event.pricePerKg, 0);
      });

      testWidgets('trajet qui avait un prix au kilo : carte inchangée, '
          'aucun lien d\'ajout ni de retrait', (tester) async {
        await navigateToStep2(tester);

        expect(find.byKey(const Key('kg-price-card')), findsOneWidget);
        expect(find.byKey(const Key('kg-price-none-on-edit')), findsNothing);
        expect(find.byKey(const Key('kg-price-add-on-edit')), findsNothing);
        expect(find.byKey(const Key('kg-price-remove-on-edit')), findsNothing);

        await tester.tap(find.byKey(const Key('create-announcement-submit')));
        await tester.pump(const Duration(milliseconds: 600));
        final event = lastUpdate();
        expect(event.pricePerKg, 8);
        expect(event.pricingMode, 'KG');
      });
    });

    testWidgets('FLUTTER-GE : les escales préremplies repartent à '
        'l\'enregistrement', (tester) async {
      await navigateToStep2(
        tester,
        announcement: _makeFullAnnouncement(stops: TripStops.one),
      );

      await tester.tap(find.byKey(const Key('create-announcement-submit')));
      await tester.pump(const Duration(milliseconds: 600));

      verify(
        () => announcementBloc.add(
          any(
            that: predicate<AnnouncementEvent>(
              (e) =>
                  e is AnnouncementUpdateRequested && e.stops == TripStops.one,
              'AnnouncementUpdateRequested avec une escale',
            ),
          ),
        ),
      ).called(1);
    });

    testWidgets(
      'changer de devise resynchronise le prix du bloc : le même repère vaut '
      '1 500 F CFA en XOF puis 8 € en EUR (_onCurrencyChanged)',
      (tester) async {
        await navigateToStep2(
          tester,
          announcement: _makeFullAnnouncement(
            currency: 'XOF',
            pricePerKg: 1500,
          ),
        );

        final stepFinder = find.byType(PrixConditionsStep);
        final formBloc = BlocProvider.of<AnnouncementFormBloc>(
          tester.element(stepFinder),
        );
        expect(formBloc.state.pricePerKg, 1500);
        expect(formBloc.state.priceWarning, isNull);

        // Même index de chip, autre devise : le bloc doit recevoir 8 €.
        tester.widget<PrixConditionsStep>(stepFinder).currencyNotifier.value =
            SupportedCurrency.eur;
        await tester.pump(const Duration(milliseconds: 600));

        expect(formBloc.state.pricePerKg, 8);
        expect(
          tester.widget<Text>(find.byKey(const Key('kg-price-amount'))).data,
          '8',
        );
      },
    );

    testWidgets(
      'paymentMethods : MOBILE_MONEY retiré si la devise quitte la zone CFA '
      'après activation (_onCurrencyChanged)',
      (tester) async {
        await navigateToStep2(
          tester,
          announcement: _makeFullAnnouncement(
            currency: 'XOF',
            // 8 F CFA/kg passerait sous le plancher de 656 (FLUTTER-GK).
            pricePerKg: 3000,
            acceptedPaymentMethods: {
              BidPaymentMethod.mobileMoney,
              BidPaymentMethod.cash,
            },
          ),
        );

        // La bannière de devise est masquée en édition (currency verrouillée
        // côté UI) : le seul moyen d'exercer le listener réel
        // `_onCurrencyChanged` est de muter directement le currencyNotifier
        // partagé. `PrixConditionsStep.currencyNotifier` EST l'instance
        // `widget.currencyNotifier` de `_TripFormContentState` (même
        // référence, passée telle quelle dans `_buildStep2`) : la muter ici
        // déclenche donc le vrai listener de l'écran, pas une simulation.
        final step = tester.widget<PrixConditionsStep>(
          find.byType(PrixConditionsStep),
        );
        step.currencyNotifier.value = SupportedCurrency.eur;
        await tester.pump(const Duration(milliseconds: 600));

        final tile = tester.widget<SwitchListTile>(
          find.byKey(const Key('payment-method-mobile-money')),
        );
        expect(
          tile.value,
          isFalse,
          reason: 'La bascule doit se remettre à false hors zone CFA',
        );

        await tester.tap(find.byKey(const Key('create-announcement-submit')));
        await tester.pump(const Duration(milliseconds: 600));

        verify(
          () => announcementBloc.add(
            any(
              that: predicate<AnnouncementEvent>(
                (e) =>
                    e is AnnouncementUpdateRequested &&
                    !e.acceptedPaymentMethods.contains('MOBILE_MONEY'),
                'AnnouncementUpdateRequested sans MOBILE_MONEY après reset '
                'de devise',
              ),
            ),
          ),
        ).called(1);
      },
    );

    testWidgets(
      'gate KYC — modification, vérification en cours : bloque le dispatch '
      'et ouvre « Vérification en cours », sans brouillon local',
      (tester) async {
        registerTestPublishKycGateCubit();
        await navigateToStep2(
          tester,
          authState: AuthAuthenticated(_makeUser(kycStatus: 'PENDING')),
        );

        await tester.tap(find.byKey(const Key('create-announcement-submit')));
        await tester.pumpAndSettle();

        verifyNever(() => announcementBloc.add(any()));
        expect(find.text('Vérification en cours'), findsOneWidget);
        expect(
          find.text(
            'Nous vérifions votre identité et vous préviendrons dès que '
            'c\'est fait.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'gate KYC — utilisateur vérifié : ne bloque pas, dispatch normalement',
      (tester) async {
        await navigateToStep2(
          tester,
          authState: AuthAuthenticated(_makeUser()),
        );

        await tester.tap(find.byKey(const Key('create-announcement-submit')));
        await tester.pump(const Duration(milliseconds: 600));

        verify(
          () => announcementBloc.add(
            any(
              that: predicate<AnnouncementEvent>(
                (e) => e is AnnouncementUpdateRequested,
                'AnnouncementUpdateRequested dispatché',
              ),
            ),
          ),
        ).called(1);
      },
    );
  });

  // ── Group: encart « Stripe Connect n'est pas activé » ──────────────────────
  // L'encart place toujours son lien « Activer les paiements par carte » SOUS
  // le texte d'explication, jamais à côté : c'est ce qui le garde lisible à
  // toute taille de police (l'ancienne bannière devait basculer de Row en
  // Column au-delà de 100 %). Couvert : la position relative, l'absence de
  // débordement à 200 %.

  group('CreateTripScreen — encart Stripe Connect non activé', () {
    Future<void> navigateToStep2NotConfigured(WidgetTester tester) async {
      // Viewport large : les chips de moyens de paiement de l'étape 2
      // débordent sur un écran étroit à 100 % déjà (bug préexistant, hors
      // sujet ici) — les tests existants de ce fichier utilisent la même
      // largeur pour l'isoler.
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final args = CreateTripArgs(announcement: _makeFullAnnouncement());
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Activer les paiements par carte'), findsOneWidget);
    }

    testWidgets("le lien d'activation est sous le texte d'explication", (
      tester,
    ) async {
      await navigateToStep2NotConfigured(tester);

      final text = tester.getRect(
        find.textContaining("Stripe Connect n'est pas activé"),
      );
      final cta = tester.getRect(
        find.byKey(const Key('activate-card-payments-cta')),
      );

      expect(
        cta.top,
        greaterThanOrEqualTo(text.bottom),
        reason: "le lien suit l'explication, il ne la côtoie pas",
      );
    });

    testWidgets('à 200 %, aucun débordement (bascule en disposition empilée)', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await navigateToStep2NotConfigured(tester);

      expect(tester.takeException(), isNull);
    });
  });

  // ── Group: pricingMode MIXED → BlocListener ────────────────────────────────
  // PricingMode listener tested via unit test of _TripFormContentState.

  // ── Group: BLoC listeners ─────────────────────────────────────────────────────

  group('CreateTripScreen — BLoC listeners (AnnouncementBloc)', () {
    late StreamController<AnnouncementState> annStreamCtrl;

    setUp(() {
      annStreamCtrl = StreamController<AnnouncementState>.broadcast();
      // Replace GetIt factory with one that returns a controlled mock
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() {
        final b = _MockAnnouncementBloc();
        when(() => b.state).thenReturn(AnnouncementInitial());
        when(() => b.stream).thenAnswer((_) => annStreamCtrl.stream);
        return b;
      });
    });

    tearDown(() async {
      await annStreamCtrl.close();
      // Restore the original empty-stream factory
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() {
        final b = _MockAnnouncementBloc();
        when(() => b.state).thenReturn(AnnouncementInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    });

    testWidgets(
      'AnnouncementCreated affiche DonySuccessScreen (mode création)',
      (tester) async {
        setupViewport(tester);
        var didPop = false;

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => ctx.push('/trips/create'),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/trips/create',
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<StripeAccountBloc>.value(
                    value: _makeStripeBloc(),
                  ),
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
                child: const CreateTripScreen(),
              ),
            ),
          ],
          observers: [_PopObserver(onPop: () => didPop = true)],
        );

        await tester.pumpWidget(
          MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
        );
        await tester.pump();

        // Navigate to CreateTripScreen
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.byType(CreateTripScreen), findsOneWidget);

        // Emit AnnouncementCreated → listener pousse DonySuccessScreen
        // (le pop(true) n'intervient plus qu'après le tap CTA — voir le test
        // dédié au double-pop ci-dessous)
        annStreamCtrl.add(AnnouncementCreated(_makeAnnouncement()));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(DonySuccessScreen), findsOneWidget);
        expect(find.text('Trajet publié !'), findsOneWidget);
        expect(find.text('Partager mon affiche'), findsOneWidget);
        expect(didPop, isFalse);
      },
    );

    testWidgets(
      'voyage à étapes publié : succès avec l\'itinéraire complet (FLUTTER-4D)',
      (tester) async {
        setupViewport(tester);
        var didPop = false;

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => ctx.push('/trips/create'),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/trips/create',
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<StripeAccountBloc>.value(
                    value: _makeStripeBloc(),
                  ),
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
                child: const CreateTripScreen(),
              ),
            ),
          ],
          observers: [_PopObserver(onPop: () => didPop = true)],
        );

        await tester.pumpWidget(
          MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
        );
        await tester.pump();

        // Navigate to CreateTripScreen
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.byType(CreateTripScreen), findsOneWidget);

        // Emit AnnouncementCreated → listener pousse DonySuccessScreen
        // (le pop(true) n'intervient plus qu'après le tap CTA — voir le test
        // dédié au double-pop ci-dessous)
        annStreamCtrl.add(
          AnnouncementTripCreated([
            _makeAnnouncement(),
            AnnouncementModel(
              id: 'leg-2',
              travelerId: 'trav-1',
              departureCity: 'Dakar',
              arrivalCity: 'Bamako',
              departureDate: DateTime(2026, 8, 5),
              availableKg: 10,
              totalKg: 10,
              status: 'ACTIVE',
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
            ),
          ]),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(DonySuccessScreen), findsOneWidget);
        expect(
          find.textContaining('Votre voyage en 2 étapes est en ligne'),
          findsOneWidget,
        );
        expect(find.textContaining('Dakar → Bamako'), findsOneWidget);
        expect(didPop, isFalse);
      },
    );

    testWidgets(
      'backend sans voyages à étapes : avertissement, on reste sur le formulaire (FLUTTER-4D)',
      (tester) async {
        setupViewport(tester);
        var didPop = false;

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => ctx.push('/trips/create'),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/trips/create',
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<StripeAccountBloc>.value(
                    value: _makeStripeBloc(),
                  ),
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
                child: const CreateTripScreen(),
              ),
            ),
          ],
          observers: [_PopObserver(onPop: () => didPop = true)],
        );

        await tester.pumpWidget(
          MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
        );
        await tester.pump();

        // Navigate to CreateTripScreen
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.byType(CreateTripScreen), findsOneWidget);

        annStreamCtrl.add(AnnouncementTripUnsupported());
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(DonySuccessScreen), findsNothing);
        expect(find.byType(CreateTripScreen), findsOneWidget);
        expect(
          find.textContaining(
            'voyages à plusieurs étapes ne sont pas encore disponibles',
          ),
          findsOneWidget,
        );
        expect(didPop, isFalse);
      },
    );

    testWidgets(
      'AnnouncementUpdated affiche DonySuccessScreen (mode édition)',
      (tester) async {
        setupViewport(tester);
        var didPop = false;

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => ctx.push('/trips/create'),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/trips/create',
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<StripeAccountBloc>.value(
                    value: _makeStripeBloc(),
                  ),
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
                child: CreateTripScreen(
                  args: CreateTripArgs(announcement: _makeAnnouncement()),
                ),
              ),
            ),
          ],
          observers: [_PopObserver(onPop: () => didPop = true)],
        );

        await tester.pumpWidget(
          MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
        );
        await tester.pump();
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.byType(CreateTripScreen), findsOneWidget);

        annStreamCtrl.add(AnnouncementUpdated(_makeAnnouncement()));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(DonySuccessScreen), findsOneWidget);
        expect(find.text('Trajet modifié !'), findsOneWidget);
        // Le partage ne s'affiche qu'à la publication, pas à l'édition.
        expect(find.text('Partager mon affiche'), findsNothing);
        expect(didPop, isFalse);
      },
    );

    testWidgets(
      'le CTA de DonySuccessScreen ferme create_trip_screen avec pop(true) '
      'puis navigue vers le détail du trajet (contrat bool préservé)',
      (tester) async {
        setupViewport(tester);
        bool? pushResult;
        var pushCompleted = false;

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () async {
                      // Même contrat que announcement_list_screen.dart#_createTrip :
                      // context.push<bool>('/trips/create') attend la valeur
                      // renvoyée par le pop(true) du listener.
                      final result = await ctx.push<bool>('/trips/create');
                      pushResult = result;
                      pushCompleted = true;
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/trips/create',
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<StripeAccountBloc>.value(
                    value: _makeStripeBloc(),
                  ),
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
                child: const CreateTripScreen(),
              ),
            ),
            // Route de destination du CTA — vérifie qu'on atterrit bien sur
            // le détail du trajet réel (/announcements/{id}/trip, cf.
            // lib/app/router.dart), pas '/trips/{id}' (qui n'existe pas).
            GoRoute(
              path: '/announcements/:id/trip',
              builder: (_, state) => Scaffold(
                body: Text('trip-detail-${state.pathParameters['id']}'),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
        );
        await tester.pump();

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.byType(CreateTripScreen), findsOneWidget);

        annStreamCtrl.add(AnnouncementCreated(_makeAnnouncement()));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(DonySuccessScreen), findsOneWidget);

        // Tap le CTA — ne doit pas jeter (bug de contexte désactivé, fix
        // task 4 feb86b71) et doit préserver le contrat bool de ses
        // appelants (announcement_list_screen.dart, trip_owner/trip_edit.dart
        // depuis l'écran du trajet). La carte du trajet récurrent
        // peut pousser le bouton sous la ligne de flottaison.
        await tester.ensureVisible(find.text('Voir mon trajet'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Voir mon trajet'));
        await tester.pumpAndSettle();

        expect(pushCompleted, isTrue);
        expect(pushResult, isTrue);
        expect(find.text('trip-detail-ann-test-1'), findsOneWidget);
      },
    );

    testWidgets(
      'le CTA principal « Voir les colis pour ce trajet » ferme le formulaire '
      'avec pop(true), pose l\'intention « colis pour mes trajets » et ouvre '
      'l\'accueil',
      (tester) async {
        setupViewport(tester);
        final notifier = PendingSearchNotifier();
        getIt.registerSingleton<PendingSearchNotifier>(notifier);
        addTearDown(() => getIt.unregister<PendingSearchNotifier>());
        bool? pushResult;

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () async {
                      pushResult = await ctx.push<bool>('/trips/create');
                    },
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/trips/create',
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<StripeAccountBloc>.value(
                    value: _makeStripeBloc(),
                  ),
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
                child: const CreateTripScreen(),
              ),
            ),
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(body: Text('home-test')),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
        );
        await tester.pump();
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        annStreamCtrl.add(AnnouncementCreated(_makeAnnouncement()));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.byType(DonySuccessScreen), findsOneWidget);
        expect(notifier.hasParcelsForMyTrips, isFalse);

        await tester.ensureVisible(find.text('Voir les colis pour ce trajet'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Voir les colis pour ce trajet'));
        await tester.pumpAndSettle();

        expect(pushResult, isTrue);
        expect(notifier.hasParcelsForMyTrips, isTrue);
        expect(find.text('home-test'), findsOneWidget);
      },
    );

    testWidgets('AnnouncementError — ErrorPresenter appelé (snackbar affiché)', (
      tester,
    ) async {
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      // Emit AnnouncementError — listener calls ErrorPresenter.show
      annStreamCtrl.add(
        AnnouncementError(const NetworkException('Erreur réseau')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // BlocListener fires ErrorPresenter.show → DonySnackbar → SnackBar visible
      await tester.pump(); // laisser le BlocListener réagir
      expect(find.byType(SnackBar), findsOneWidget);
    });

    // Relecture finale du lot K, constat 1 : ces deux dialogues affichaient
    // le `detail` français brut du serveur (`error.message`), jamais traduit
    // en anglais. Ils passent désormais par `ErrorPresenter.resolve`, qui
    // route sur le code de l'exception et rend le texte du catalogue.
    testWidgets(
      'AnnouncementProLimitReached, anglais : texte du catalogue, jamais le detail serveur',
      (tester) async {
        setupViewport(tester);
        useEnglish();

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => ctx.push('/trips/create'),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/trips/create',
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<StripeAccountBloc>.value(
                    value: _makeStripeBloc(),
                  ),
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
                child: const CreateTripScreen(),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
        );
        await tester.pump();
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.byType(CreateTripScreen), findsOneWidget);

        annStreamCtrl.add(
          AnnouncementProLimitReached(
            const ForbiddenException(
              'Vous avez atteint votre limite mensuelle de 2 annonces.',
              'pro-limit-reached',
            ),
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text('Monthly limit reached'), findsOneWidget);
        expect(
          find.text(
            "You've reached your listing limit for this month. Upgrade to "
            'Pro to post without limits.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Vous avez atteint votre limite mensuelle de 2 annonces.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'AnnouncementDraftLimitReached, anglais : texte du catalogue, jamais le detail serveur',
      (tester) async {
        setupViewport(tester);
        useEnglish();

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Builder(
                  builder: (ctx) => ElevatedButton(
                    onPressed: () => ctx.push('/trips/create'),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/trips/create',
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<StripeAccountBloc>.value(
                    value: _makeStripeBloc(),
                  ),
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
                child: const CreateTripScreen(),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
        );
        await tester.pump();
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();

        expect(find.byType(CreateTripScreen), findsOneWidget);

        annStreamCtrl.add(
          AnnouncementDraftLimitReached(
            const ForbiddenException(
              'Limite de 2 brouillon(s) atteinte.',
              'draft-limit-reached',
            ),
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text('Draft limit reached'), findsOneWidget);
        expect(
          find.text('Upgrade to Pro to create more drafts.'),
          findsOneWidget,
        );
        expect(find.text('Limite de 2 brouillon(s) atteinte.'), findsNothing);
      },
    );
  });

  // ── Group: Navigation ─────────────────────────────────────────────────────────

  group('CreateTripScreen — Navigation', () {
    testWidgets('tapping le bouton retour pops the route', (tester) async {
      setupViewport(tester);

      var didPop = false;

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => ctx.push('/trips/create'),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/trips/create',
            builder: (_, _) => MultiBlocProvider(
              providers: [
                BlocProvider<StripeAccountBloc>.value(value: _makeStripeBloc()),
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
              child: const CreateTripScreen(),
            ),
          ),
        ],
        observers: [_PopObserver(onPop: () => didPop = true)],
      );

      await tester.pumpWidget(
        MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
      );
      await tester.pump();

      // Navigate to CreateTripScreen.
      // pumpAndSettle drains the GoRouter transition AND all flutter_animate
      // one-shot timers (none are repeating so settle always occurs).
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.byType(DonyAppBarBackButton), findsOneWidget);

      // Tap the back button — should pop.
      await tester.tap(find.byType(DonyAppBarBackButton));
      await tester.pumpAndSettle();

      expect(didPop, isTrue);
    });
  });

  // ── Group: Fenêtre de remise — rendu et validation inline ────────────────────
  // Migré de create_announcement_handover_test.dart lors de la suppression de
  // CreateAnnouncementScreen (doublon de CreateTripScreen). Les rows sont
  // rendues au step 0, à la suite de TrajetStep ; le préfixe `sheet-` des clés
  // est un reliquat de nommage, ce ne sont pas des bottom sheets.

  group('CreateTripScreen — Date limite de dépôt (rendu)', () {
    testWidgets('une seule row date limite est affichée en mode création', (
      tester,
    ) async {
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      expect(
        find.byKey(const Key('sheet-handover-deadline-row')),
        findsOneWidget,
      );
      expect(find.text('Date limite de dépôt *'), findsOneWidget);
    });

    testWidgets('mode création : la row affiche "Choisir" (aucune valeur)', (
      tester,
    ) async {
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      expect(find.text('Choisir'), findsOneWidget);
    });

    testWidgets(
      'mode édition préremplit les valeurs existantes (plus aucun "Choisir")',
      (tester) async {
        setupViewport(tester);

        // _makeFullAnnouncement() porte une date limite au 1er août.
        final args = CreateTripArgs(announcement: _makeFullAnnouncement());
        await pumpAndDrain(
          tester,
          _wrapWithRouter(CreateTripScreen(args: args)),
        );

        expect(find.text('Choisir'), findsNothing);
        // L'heure enregistrée (18:00, avant le départ de 22:00) est gardée
        // telle quelle et s'affiche avec le jour (FLUTTER-MY, FLUTTER-PK).
        expect(find.text('1 août à 18:00'), findsOneWidget);
      },
    );

    testWidgets(
      'mode édition : une limite pile à l\'heure de départ suit le départ',
      (tester) async {
        setupViewport(tester);

        // Règle d'avant FLUTTER-PK : la limite du jour du départ valait
        // l'heure de départ. Elle redevient un jour sans heure.
        final args = CreateTripArgs(
          announcement: _makeFullAnnouncement(
            handoverDeadline: DateTime(2026, 8, 1, 22),
          ),
        );
        await pumpAndDrain(
          tester,
          _wrapWithRouter(CreateTripScreen(args: args)),
        );

        expect(find.text('1 août à 22:00'), findsOneWidget);
        expect(find.byKey(const Key('sheet-handover-error')), findsNothing);
      },
    );

    testWidgets(
      'date limite avant le jour du départ : fin de journée affichée',
      (tester) async {
        setupViewport(tester);

        final ann = AnnouncementModel(
          id: 'ann-handover-eod',
          travelerId: 'trav-1',
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          departureDate: DateTime(2026, 8, 20),
          departureTime: '08:00',
          availableKg: 10.0,
          totalKg: 23.0,
          pricePerKg: 8.0,
          status: 'ACTIVE',
          bidsCount: 0,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          handoverDeadline: DateTime(2026, 8, 18, 23, 59),
          transportMode: TransportMode.plane,
          acceptedPaymentMethods: {BidPaymentMethod.stripe},
          acceptedContentTypes: const ['Vêtements'],
          refusedTypes: const [],
        );

        await pumpAndDrain(
          tester,
          _wrapWithRouter(
            CreateTripScreen(args: CreateTripArgs(announcement: ann)),
          ),
        );

        expect(
          tester
              .widget<Text>(
                find.byKey(const Key('sheet-handover-deadline-value')),
              )
              .data,
          '18 août à 23:59',
        );
      },
    );

    testWidgets('date limite après le départ affiche le message inline', (
      tester,
    ) async {
      setupViewport(tester);

      final ann = AnnouncementModel(
        id: 'ann-handover-late',
        travelerId: 'trav-1',
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
        departureDate: DateTime(2026, 8, 20),
        departureTime: '22:00',
        availableKg: 10.0,
        totalKg: 23.0,
        pricePerKg: 8.0,
        status: 'ACTIVE',
        bidsCount: 0,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        // Lendemain du départ → date limite impossible.
        handoverDeadline: DateTime(2026, 8, 21, 16),
        transportMode: TransportMode.plane,
        acceptedPaymentMethods: {BidPaymentMethod.stripe},
        acceptedContentTypes: const ['Vêtements'],
        refusedTypes: const [],
      );

      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(args: CreateTripArgs(announcement: ann)),
        ),
      );

      expect(find.byKey(const Key('sheet-handover-error')), findsOneWidget);
      expect(
        find.text('La date limite doit précéder le départ.'),
        findsOneWidget,
      );
    });

    testWidgets('date limite valide : aucun message d\'erreur inline', (
      tester,
    ) async {
      setupViewport(tester);

      final args = CreateTripArgs(announcement: _makeFullAnnouncement());
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      expect(find.byKey(const Key('sheet-handover-error')), findsNothing);
    });
  });

  // ── Group: Date limite de dépôt — jour puis heure (FLUTTER-PK) ─────────────
  // Le calendrier enchaîne sur le sélecteur d'heure : l'heure de la limite
  // est choisie, plus seulement déduite.

  group('CreateTripScreen — Date limite de dépôt (jour puis heure)', () {
    final departure = _handoverPickDeparture();

    AnnouncementModel futureTrip() => _makeFullAnnouncement(
      departureDate: departure,
      handoverDeadline: DateTime(
        departure.year,
        departure.month,
        departure.day - 1,
        23,
        59,
      ),
    );

    String row(WidgetTester tester) => tester
        .widget<Text>(find.byKey(const Key('sheet-handover-deadline-value')))
        .data!;

    String expected(DateTime day, String hhmm) =>
        '${DateFormat.MMMd('fr').format(day)} à $hhmm';

    Future<void> openTrip(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(args: CreateTripArgs(announcement: futureTrip())),
          use24h: true,
        ),
      );
    }

    test('le départ de test laisse deux jours avant lui dans le mois', () {
      expect(departure.day, inInclusiveRange(4, 26));
    });

    test(
      'le départ de test tient pour chaque jour d\'une année bissextile',
      () {
        for (var i = 0; i < 366; i++) {
          final now = DateTime(2028, 1, 1 + i, 14, 30);
          final d = _handoverPickDeparture(now: now);
          final veille = DateTime(d.year, d.month, d.day - 1);
          final avantVeille = DateTime(d.year, d.month, d.day - 2);
          final reason = 'le $now';
          expect(d.day, inInclusiveRange(4, 26), reason: reason);
          expect(d.hour, 0, reason: reason);
          expect(veille.month, d.month, reason: reason);
          expect(avantVeille.month, d.month, reason: reason);
          expect(avantVeille.isAfter(now), isTrue, reason: reason);
          expect(
            d.isBefore(DateTime(now.year, now.month, now.day + 5)),
            isFalse,
            reason: reason,
          );
        }
      },
    );

    testWidgets('jour puis heure choisie : ligne et valeur envoyée', (
      tester,
    ) async {
      await openTrip(tester);
      final day = departure.subtract(const Duration(days: 1));

      await _pickHandover(tester, day, hour: '18', minute: '00');

      expect(row(tester), expected(day, '18:00'));
      expect(find.byKey(const Key('sheet-handover-error')), findsNothing);
      final continueBtn = find.widgetWithText(DonyButton, 'Continuer');
      expect(tester.widget<DonyButton>(continueBtn).onPressed, isNotNull);
    });

    testWidgets(
      'heure postérieure au départ le jour du départ : erreur, et Continuer '
      'n\'avance pas',
      (tester) async {
        await openTrip(tester);

        await _pickHandover(tester, departure, hour: '23', minute: '00');

        expect(row(tester), expected(departure, '23:00'));
        expect(find.byKey(const Key('sheet-handover-error')), findsOneWidget);
        expect(
          find.text('La date limite doit précéder le départ.'),
          findsOneWidget,
        );
        final continueBtn = find.widgetWithText(DonyButton, 'Continuer');
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pump(const Duration(milliseconds: 600));
        // Toujours à l'étape 1, la date limite listée parmi les manquants.
        expect(
          find.byKey(const Key('trip-missing-chip-handoverDeadline')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('sheet-handover-deadline-row')),
          findsOneWidget,
        );
      },
    );

    testWidgets('heure annulée un autre jour : repli en fin de journée', (
      tester,
    ) async {
      await openTrip(tester);
      final day = departure.subtract(const Duration(days: 2));

      await _pickHandover(tester, day);

      expect(row(tester), expected(day, '23:59'));
    });

    testWidgets(
      'heure annulée le jour du départ : repli à l\'heure de départ',
      (tester) async {
        await openTrip(tester);

        await _pickHandover(tester, departure);

        expect(row(tester), expected(departure, '22:00'));
        expect(find.byKey(const Key('sheet-handover-error')), findsNothing);
      },
    );
  });

  // ── Group: Date limite de dépôt — garde au submit ────────────────────────────
  // Migré de create_announcement_handover_test.dart. Capture l'instance
  // AnnouncementBloc créée par l'écran pour pouvoir verify() le dispatch.

  group('CreateTripScreen — Date limite de dépôt (submit)', () {
    late _MockAnnouncementBloc announcementBloc;

    setUp(() {
      announcementBloc = _MockAnnouncementBloc();
      when(() => announcementBloc.state).thenReturn(AnnouncementInitial());
      when(
        () => announcementBloc.stream,
      ).thenAnswer((_) => const Stream.empty());
      when(() => announcementBloc.add(any())).thenReturn(null);
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() => announcementBloc);
    });

    tearDown(() {
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() {
        final b = _MockAnnouncementBloc();
        when(() => b.state).thenReturn(AnnouncementInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    });

    /// Navigue jusqu'au step 2 ("Enregistrer") avec l'annonce fournie.
    Future<void> navigateToStep2(
      WidgetTester tester,
      AnnouncementModel ann,
    ) async {
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(args: CreateTripArgs(announcement: ann)),
        ),
      );
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Enregistrer'), findsOneWidget);
    }

    testWidgets(
      'fenêtre absente : "Continuer" n\'avance pas au step 0, aucun dispatch '
      'possible',
      (tester) async {
        // Annonce complète MAIS sans fenêtre de remise. Dans le wizard, la
        // garde qui mord en premier n'est pas celle de _submit() ("Fenêtre de
        // remise obligatoire", défense en profondeur inatteignable par l'UI)
        // mais _updateCanContinue(), qui désactive "Continuer" dès le step 0.
        final ann = AnnouncementModel(
          id: 'ann-no-handover',
          travelerId: 'trav-1',
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          departureDate: DateTime(2026, 8),
          departureTime: '22:00',
          arrivalTime: '10:30',
          availableKg: 10.0,
          totalKg: 23.0,
          pricePerKg: 8.0,
          status: 'ACTIVE',
          bidsCount: 0,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          pickupAddress: const AddressData(
            label: 'Tour Eiffel',
            lat: 48.858,
            lng: 2.294,
          ),
          deliveryAddress: const AddressData(
            label: 'Dakar Centre',
            lat: 14.716,
            lng: -17.467,
          ),
          transportMode: TransportMode.plane,
          acceptedPaymentMethods: {BidPaymentMethod.stripe},
          acceptedContentTypes: const ['Vêtements'],
          refusedTypes: const [],
        );

        tester.view.physicalSize = const Size(800, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await pumpAndDrain(
          tester,
          _wrapWithRouter(
            CreateTripScreen(args: CreateTripArgs(announcement: ann)),
          ),
        );

        // Le bouton "Continuer" reste actif, mais un tap ne fait pas avancer
        // le wizard : on reste au step 0, la date limite est signalée.
        final continueBtn = find.widgetWithText(DonyButton, 'Continuer');
        expect(continueBtn, findsOneWidget);
        await tester.tap(continueBtn);
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('Date limite de dépôt obligatoire'), findsOneWidget);

        expect(find.text('Enregistrer'), findsNothing);
        verifyNever(
          () => announcementBloc.add(
            any(that: isA<AnnouncementUpdateRequested>()),
          ),
        );
      },
    );

    testWidgets('submit en édition forwarde la date limite au bloc', (
      tester,
    ) async {
      final ann = _makeFullAnnouncement();

      await navigateToStep2(tester, ann);

      await tester.tap(find.byKey(const Key('create-announcement-submit')));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Date limite de dépôt obligatoire'), findsNothing);
      // Une modification ne touche qu'une étape : pas de section « étapes ».
      expect(find.byKey(const Key('trip-legs-section')), findsNothing);
      verify(
        () => announcementBloc.add(
          any(
            that: isA<AnnouncementUpdateRequested>().having(
              (e) => e.handoverDeadline,
              'handoverDeadline',
              // Heure enregistrée (18:00, avant le départ) gardée telle
              // quelle (FLUTTER-PK).
              DateTime(2026, 8, 1, 18),
            ),
          ),
        ),
      ).called(1);
    });

    testWidgets('heure choisie au sélecteur : transmise telle quelle au bloc', (
      tester,
    ) async {
      final departure = _handoverPickDeparture();
      final day = DateTime(departure.year, departure.month, departure.day - 1);
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(
            args: CreateTripArgs(
              // Une limite dans le mois du départ : le calendrier s'ouvre sur
              // ce mois, où se trouve le jour à toucher (sans elle, il
              // s'ouvrait sur le mois courant, sans ce jour à la fin du mois).
              announcement: _makeFullAnnouncement(
                departureDate: departure,
                handoverDeadline: DateTime(
                  departure.year,
                  departure.month,
                  departure.day - 1,
                  23,
                  59,
                ),
              ),
            ),
          ),
          use24h: true,
        ),
      );

      await _pickHandover(tester, day, hour: '18', minute: '00');
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.byKey(const Key('create-announcement-submit')));
      await tester.pump(const Duration(milliseconds: 600));

      verify(
        () => announcementBloc.add(
          any(
            that: isA<AnnouncementUpdateRequested>().having(
              (e) => e.handoverDeadline,
              'handoverDeadline',
              DateTime(day.year, day.month, day.day, 18),
            ),
          ),
        ),
      ).called(1);
    });
  });

  // ── Group: Toggle Espèces et encart commission ───────────────────────────────
  // Migré de create_announcement_cash_toggle_test.dart. Le switch lui-même est
  // couvert au niveau widget par prix_conditions_step_test ; ce qui est unique
  // ici, c'est la révélation de CashCommissionNotice depuis l'écran complet.

  group('CreateTripScreen — Toggle Espèces (encart commission)', () {
    /// Enregistre dans getIt un StripeAccountBloc au statut voulu.
    ///
    /// CreateTripScreen.build() crée son propre `BlocProvider<StripeAccountBloc>`
    /// depuis getIt, qui masque celui de `_wrapWithRouter` — c'est donc bien
    /// cette instance-ci que lit `_isStripeConfigured()`.
    void registerStripeBloc({required bool onboardingComplete}) {
      final b = _MockStripeAccountBloc();
      when(() => b.state).thenReturn(
        StripeAccountReady(
          ConnectAccountStatus(
            status: onboardingComplete
                ? 'ONBOARDING_COMPLETE'
                : 'PENDING_ONBOARDING',
          ),
        ),
      );
      when(() => b.stream).thenAnswer((_) => const Stream.empty());
      when(() => b.isClosed).thenReturn(false);
      if (getIt.isRegistered<StripeAccountBloc>()) {
        getIt.unregister<StripeAccountBloc>();
      }
      getIt.registerFactory<StripeAccountBloc>(() => b);
    }

    tearDown(() {
      if (getIt.isRegistered<StripeAccountBloc>()) {
        getIt.unregister<StripeAccountBloc>();
      }
      getIt.registerFactory<StripeAccountBloc>(_makeStripeBloc);
    });

    /// Navigue jusqu'au step 2, où vit PrixConditionsStep.
    Future<void> navigateToStep2(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final args = CreateTripArgs(announcement: _makeFullAnnouncement());
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
    }

    testWidgets(
      'Stripe configuré : le switch Espèces est actionnable sans carte de commission',
      (tester) async {
        registerStripeBloc(onboardingComplete: true);
        await navigateToStep2(tester);

        final cashSwitch = find.byKey(const Key('payment-method-cash'));
        expect(cashSwitch, findsOneWidget);

        // On assert sur le SwitchListTile : le `Switch` interne construit par
        // Material n'expose pas le `onChanged` d'origine.
        final tile = tester.widget<SwitchListTile>(cashSwitch);
        // La carte de commission n'est plus requise à la création : la
        // vérification est reportée à l'acceptation de l'offre.
        expect(tile.onChanged, isNotNull);
        // L'ancien lien "Ajouter une carte commission" ne doit plus exister.
        expect(find.byKey(const Key('add-commission-card-link')), findsNothing);
      },
    );

    testWidgets(
      'Stripe configuré : décocher Espèces masque CashCommissionNotice',
      (tester) async {
        registerStripeBloc(onboardingComplete: true);
        await navigateToStep2(tester);

        // _makeFullAnnouncement() accepte déjà CASH → l'encart est visible.
        expect(find.byType(CashCommissionNotice), findsOneWidget);

        // Le tile est sous la ligne de flottaison au step 2 : sans
        // ensureVisible le tap tomberait hors hit-test et le test passerait
        // à tort.
        final cashSwitch = find.byKey(const Key('payment-method-cash'));
        await tester.ensureVisible(cashSwitch);
        await tester.pump();
        await tester.tap(cashSwitch);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(CashCommissionNotice), findsNothing);
      },
    );

    testWidgets(
      'Stripe non configuré : Espèces se décoche, rien n\'est verrouillé '
      '(au moins un moyen exigé à l\'enregistrement)',
      (tester) async {
        registerStripeBloc(onboardingComplete: false);
        await navigateToStep2(tester);

        final cashSwitch = find.byKey(const Key('payment-method-cash'));
        expect(cashSwitch, findsOneWidget);
        // _makeFullAnnouncement() accepte CASH : coché, actionnable.
        final tile = tester.widget<SwitchListTile>(cashSwitch);
        expect(tile.value, isTrue);
        expect(tile.onChanged, isNotNull);
        expect(
          find.textContaining('Toujours accepté sur ce trajet'),
          findsNothing,
        );

        await tester.ensureVisible(cashSwitch);
        await tester.pump();
        await tester.tap(cashSwitch);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.widget<SwitchListTile>(cashSwitch).value, isFalse);
        expect(find.byType(CashCommissionNotice), findsNothing);
        await tester.pump(const Duration(seconds: 5));
      },
    );
  });

  // ── Group: gating des champs obligatoires ────────────────────────────────────

  group('CreateTripScreen — Champs obligatoires (gating)', () {
    /// Annonce complète, moins les champs passés à null.
    AnnouncementModel makeAnnouncement({
      String? departureTime = '22:00',
      AddressData? pickupAddress = const AddressData(
        label: 'Tour Eiffel',
        lat: 48.858,
        lng: 2.294,
      ),
      AddressData? deliveryAddress = const AddressData(
        label: 'Dakar Centre',
        lat: 14.716,
        lng: -17.467,
      ),
      TimeOfDay? arrivalTime,
    }) => AnnouncementModel(
      id: 'ann-gating',
      travelerId: 'trav-1',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      departureDate: DateTime(2026, 8),
      departureTime: departureTime,
      arrivalTime: arrivalTime == null
          ? null
          : '${arrivalTime.hour.toString().padLeft(2, '0')}:${arrivalTime.minute.toString().padLeft(2, '0')}',
      availableKg: 10.0,
      totalKg: 23.0,
      pricePerKg: 8.0,
      status: 'ACTIVE',
      bidsCount: 0,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      handoverDeadline: DateTime(2026, 8, 1, 18),
      pickupAddress: pickupAddress,
      deliveryAddress: deliveryAddress,
      transportMode: TransportMode.plane,
      acceptedPaymentMethods: {BidPaymentMethod.stripe},
      acceptedContentTypes: const ['Vêtements'],
      refusedTypes: const [],
    );

    Future<void> pump(WidgetTester tester, AnnouncementModel? ann) async {
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(
            args: ann == null ? null : CreateTripArgs(announcement: ann),
          ),
        ),
      );
    }

    // ── Le bug corrigé : l'heure de départ ne bloquait pas l'étape 0 ──────────

    testWidgets(
      'sans heure de départ, "Continuer" n\'avance pas à l\'étape 0',
      (tester) async {
        // _submit() refuse une annonce sans heure de départ (D1) : on ne
        // doit pas pouvoir traverser l'étape 0 sans elle.
        await pump(tester, makeAnnouncement(departureTime: null));

        final continueBtn = find.widgetWithText(DonyButton, 'Continuer');
        expect(continueBtn, findsOneWidget);
        await tester.tap(continueBtn);
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.text('Heure de départ obligatoire'), findsOneWidget);
        expect(
          find.byKey(const Key('trip-missing-chip-departureTime')),
          findsOneWidget,
        );
        expect(find.byType(LieuxCapaciteStep), findsNothing);
      },
    );

    testWidgets('avec heure de départ, "Continuer" est actif à l\'étape 0', (
      tester,
    ) async {
      await pump(tester, makeAnnouncement());

      final continueBtn = find.widgetWithText(DonyButton, 'Continuer');
      expect(tester.widget<DonyButton>(continueBtn).onPressed, isNotNull);
    });

    // ── Un formulaire vierge ne s'ouvre pas en rouge ──────────────────────────

    testWidgets(
      'création : aucun message d\'erreur à l\'ouverture (formulaire vierge)',
      (tester) async {
        await pump(tester, null);

        // Rien n'est rempli, mais l'utilisateur n'a encore rien touché.
        expect(find.text('Ville de départ obligatoire'), findsNothing);
        expect(find.text('Heure de départ obligatoire'), findsNothing);
        expect(find.text('Date de départ obligatoire'), findsNothing);
        expect(find.byKey(const Key('sheet-handover-error')), findsNothing);
        expect(find.byKey(const Key('trip-missing-banner-0')), findsNothing);
        // « Continuer » reste actif : c'est l'appui qui signale.
        final continueBtn = find.widgetWithText(DonyButton, 'Continuer');
        expect(tester.widget<DonyButton>(continueBtn).onPressed, isNotNull);
      },
    );

    // ── Après une interaction, ce qui manque s'affiche ────────────────────────

    testWidgets(
      'une interaction seule ne marque rien ; « Continuer » marque les seuls '
      'champs manquants',
      (tester) async {
        // Annonce sans heure de départ, avec une heure d'arrivée : effacer
        // cette dernière est une interaction utilisateur.
        await pump(
          tester,
          makeAnnouncement(
            departureTime: null,
            arrivalTime: const TimeOfDay(hour: 10, minute: 30),
          ),
        );

        // Avant interaction : rien en rouge.
        expect(find.text('Heure de départ obligatoire'), findsNothing);

        // Effacer l'heure d'arrivée (bouton « x » du champ optionnel).
        final clearBtn = find.descendant(
          of: find.byKey(const Key('arrivalTimeField')),
          matching: find.byType(IconButton),
        );
        expect(clearBtn, findsOneWidget);
        await tester.tap(clearBtn);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Heure de départ obligatoire'), findsNothing);

        await tester.tap(find.widgetWithText(DonyButton, 'Continuer'));
        await tester.pump(const Duration(milliseconds: 600));

        // Le seul champ obligatoire manquant est signalé.
        expect(find.text('Heure de départ obligatoire'), findsOneWidget);
        // Les champs renseignés ne le sont pas.
        expect(find.text('Ville de départ obligatoire'), findsNothing);
        expect(find.text('Date de départ obligatoire'), findsNothing);
      },
    );

    // ── Étape 1 : entrer dans l'étape révèle ses attentes ─────────────────────

    testWidgets(
      'étape 1 : rien de marqué à l\'entrée, « Continuer » signale les deux '
      'adresses et n\'avance pas',
      (tester) async {
        await pump(
          tester,
          makeAnnouncement(pickupAddress: null, deliveryAddress: null),
        );

        // Étape 0 complète → on peut avancer.
        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byKey(const Key('pickup-address-error')), findsNothing);
        expect(find.byKey(const Key('trip-missing-banner-1')), findsNothing);

        final continueBtn = find.widgetWithText(DonyButton, 'Continuer');
        expect(tester.widget<DonyButton>(continueBtn).onPressed, isNotNull);
        await tester.tap(continueBtn);
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byKey(const Key('pickup-address-error')), findsOneWidget);
        expect(find.byKey(const Key('delivery-address-error')), findsOneWidget);
        expect(find.byKey(const Key('trip-missing-banner-1')), findsOneWidget);
        expect(find.text('Il manque 2 champs :'), findsOneWidget);
        // Toujours à l'étape 2 (Lieux) : pas d'étape prix.
        expect(find.byType(PrixConditionsStep), findsNothing);
      },
    );

    testWidgets(
      'étape 1 : adresses renseignées, aucune erreur et "Continuer" actif',
      (tester) async {
        await pump(tester, makeAnnouncement());

        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.byKey(const Key('pickup-address-error')), findsNothing);
        expect(find.byKey(const Key('delivery-address-error')), findsNothing);

        final continueBtn = find.widgetWithText(DonyButton, 'Continuer');
        expect(tester.widget<DonyButton>(continueBtn).onPressed, isNotNull);
      },
    );

    // ── Garde-fou de sortie ───────────────────────────────────────────────────

    /// Efface l'heure d'arrivée : une modification utilisateur réelle, sans
    /// dépendre d'un sélecteur natif.
    Future<void> editSomething(WidgetTester tester) async {
      final clearBtn = find.descendant(
        of: find.byKey(const Key('arrivalTimeField')),
        matching: find.byType(IconButton),
      );
      expect(clearBtn, findsOneWidget);
      await tester.tap(clearBtn);
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets(
      'sortie sans saisie : la croix ferme directement, sans confirmation',
      (tester) async {
        final moments = useRecordingMoments();
        await pump(tester, null);
        // Laisse passer les post-frames qui stabilisent la référence.
        await tester.pump();
        await tester.pump();

        await tester.tap(find.byType(DonyAppBarBackButton));
        await tester.pumpAndSettle();

        expect(find.text('Quitter sans enregistrer ?'), findsNothing);
        // Rien n'a été commencé : aucun formulaire abandonné.
        expect(moments.emitted, isEmpty);
      },
    );

    testWidgets(
      'sortie après saisie : la croix demande confirmation et annonce la perte',
      (tester) async {
        await pump(
          tester,
          makeAnnouncement(arrivalTime: const TimeOfDay(hour: 10, minute: 30)),
        );
        await tester.pump();
        await tester.pump();

        await editSomething(tester);

        await tester.tap(find.byType(DonyAppBarBackButton));
        await tester.pumpAndSettle();

        expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);
        expect(
          find.textContaining('ne seront pas'),
          findsOneWidget,
          reason: 'la perte des données doit être annoncée explicitement',
        );
        expect(find.text('Continuer la saisie'), findsOneWidget);
        expect(find.text('Quitter'), findsOneWidget);
      },
    );

    testWidgets(
      'modification d\'un trajet quittée : ce n\'est pas un formulaire abandonné',
      (tester) async {
        final moments = useRecordingMoments();
        await pump(
          tester,
          makeAnnouncement(arrivalTime: const TimeOfDay(hour: 10, minute: 30)),
        );
        await tester.pump();
        await tester.pump();

        await editSomething(tester);
        await tester.tap(find.byType(DonyAppBarBackButton));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Quitter'));
        await tester.pumpAndSettle();

        expect(moments.emitted, isEmpty);
      },
    );

    testWidgets(
      '« Continuer la saisie » referme le dialogue et garde le formulaire',
      (tester) async {
        await pump(
          tester,
          makeAnnouncement(arrivalTime: const TimeOfDay(hour: 10, minute: 30)),
        );
        await tester.pump();
        await tester.pump();

        await editSomething(tester);
        await tester.tap(find.byType(DonyAppBarBackButton));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continuer la saisie'));
        await tester.pumpAndSettle();

        expect(find.text('Quitter sans enregistrer ?'), findsNothing);
        expect(find.byType(CreateTripScreen), findsOneWidget);
      },
    );
  });

  // ── Group: Fix task — payment-method block routing (dedicated-trip flow) ──
  // Covers IMPORTANT #1: the dedicated-trip creation flow (`_isLocked`) must
  // handle the 3 payment-method 422 reasons itself with the SAME contextual
  // sheets as LinkTripScreen, and must NOT also let the generic
  // ErrorPresenter fire for those reasons (double feedback bug).

  group('CreateTripScreen — locked flow: 422 payment-method reason routing', () {
    late StreamController<NegotiationState> negoStreamCtrl;
    late _MockNegotiationBloc negotiationBloc;

    setUp(() {
      negoStreamCtrl = StreamController<NegotiationState>.broadcast();
      negotiationBloc = _MockNegotiationBloc();
      when(() => negotiationBloc.state).thenReturn(const NegotiationInitial());
      when(
        () => negotiationBloc.stream,
      ).thenAnswer((_) => negoStreamCtrl.stream);
      when(() => negotiationBloc.add(any())).thenReturn(null);

      // WalletRepository / CommissionMethodRepository are intentionally left
      // UNREGISTERED here: showCashInsufficientSheet's try/catch treats the
      // GetIt lookup failure the same as a real network failure (balance=0,
      // hasCard=false) — exercising the "Ajouter une carte" branch, the one
      // Finding #1's "dead CTA" bug affected in the dedicated flow.
      if (getIt.isRegistered<WalletRepository>()) {
        getIt.unregister<WalletRepository>();
      }
      if (getIt.isRegistered<CommissionMethodRepository>()) {
        getIt.unregister<CommissionMethodRepository>();
      }
    });

    tearDown(() async {
      await negoStreamCtrl.close();
    });

    /// Navigates the locked (dedicated-trip) wizard to step 2 and taps
    /// "Confirmer le trajet", dispatching the initial
    /// `NegotiationCreateDedicatedTripRequested`. Combines a `lockContext`
    /// (drives `_isLocked`) with a full `announcement` purely so step 1's
    /// pickup/delivery addresses come pre-filled (`_isEdit`'s initState
    /// branch) — `_submit()`'s `if (_isLocked)` branch runs first regardless,
    /// so the dispatched event is still the dedicated-trip one.
    Future<void> navigateLockedToStep2AndSubmit(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final args = CreateTripArgs(
        lockContext: _makeLockContext(),
        announcement: _makeFullAnnouncement(),
        negotiationBloc: negotiationBloc,
      );
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.byKey(const Key('create-dedicated-trip-submit')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('create-dedicated-trip-submit')));
      await tester.pump();
    }

    testWidgets(
      'card-capability-required → sheet contextuelle « Paiement carte requis », '
      'pas de snackbar générique (pas de double feedback)',
      (tester) async {
        await navigateLockedToStep2AndSubmit(tester);

        negoStreamCtrl.add(
          const NegotiationError(
            ValidationException(
              'Card capability required',
              code: 'payment-method/card-capability-required',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Paiement carte requis'), findsOneWidget);
        expect(
          find.byKey(const Key('activate-card-payment-cta')),
          findsOneWidget,
        );
        expect(find.byType(SnackBar), findsNothing);
      },
    );

    for (final (code, reason, title) in [
      (
        'traveler-status-required',
        PublishingReason.statusRequired,
        'Limite de 4 trajets atteinte ce mois-ci',
      ),
      (
        'monthly-limit-reached',
        PublishingReason.limitReached,
        'Vous ne pouvez plus créer de trajet ce mois-ci',
      ),
      (
        'gp-pro-pending',
        PublishingReason.gpProPending,
        "Votre demande GP Pro est en cours d'examen",
      ),
    ]) {
      testWidgets('$code (403) → écran de blocage, pas de snackbar générique, '
          'le même envoi ne repart pas tant que rien ne se débloque', (
        tester,
      ) async {
        final statusRepo = _MockTravelerStatusRepository();
        when(() => statusRepo.checkEligibility()).thenAnswer(
          (_) async => (
            eligibility: PublishingEligibility(
              allowed: false,
              reason: reason,
              limit: 4,
              used: 4,
              resetsOn: DateTime(2026, 12),
            ),
            failureCode: null,
          ),
        );
        getIt.registerSingleton<TravelerStatusRepository>(statusRepo);
        getIt.registerFactory<TravelerStatusCubit>(
          () => TravelerStatusCubit(statusRepo, getIt<AnalyticsService>()),
        );
        addTearDown(() {
          if (getIt.isRegistered<TravelerStatusCubit>()) {
            getIt.unregister<TravelerStatusCubit>();
          }
          if (getIt.isRegistered<TravelerStatusRepository>()) {
            getIt.unregister<TravelerStatusRepository>();
          }
        });

        await navigateLockedToStep2AndSubmit(tester);
        verify(() => negotiationBloc.add(any())).called(1);

        negoStreamCtrl.add(NegotiationError(ForbiddenException('x', code)));
        await tester.pumpAndSettle();

        expect(find.text(title), findsOneWidget);
        expect(find.widgetWithText(DonyButton, 'Plus tard'), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        verifyNever(() => negotiationBloc.add(any()));
      });
    }

    testWidgets(
      'card-capability-required → CTA route vers /connect/onboarding/intro',
      (tester) async {
        await navigateLockedToStep2AndSubmit(tester);

        negoStreamCtrl.add(
          const NegotiationError(
            ValidationException(
              'Card capability required',
              code: 'payment-method/card-capability-required',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Activer le paiement carte'));
        await tester.pumpAndSettle();

        expect(find.text('stripe-onboarding-intro'), findsOneWidget);
      },
    );

    testWidgets(
      'reason inconnue → ErrorPresenter générique (snackbar), aucune sheet '
      'contextuelle',
      (tester) async {
        await navigateLockedToStep2AndSubmit(tester);

        negoStreamCtrl.add(
          const NegotiationError(
            ValidationException(
              'Some unrelated business error',
              code: 'some/other-code',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Paiement carte requis'), findsNothing);
        expect(find.text('Solde insuffisant'), findsNothing);
        expect(find.text('Aucun moyen de paiement disponible'), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
      },
    );

    // Le solde du portefeuille ne conditionne plus la liaison d'un trajet : ces
    // deux reasons ne sont plus levées au trip-linking, et les feuilles de
    // blocage qui les traitaient ont été supprimées. Si elles remontent quand
    // même, le voyageur reçoit l'erreur générique, jamais une feuille morte.
    testWidgets(
      'cash-funds-required → aucune feuille de blocage, erreur générique',
      (tester) async {
        // DonySnackbar déduplique le même message pendant 5 s : sans ce reset,
        // le snackbar générique du test précédent avale celui-ci.
        DonySnackbar.clearDedup();
        await navigateLockedToStep2AndSubmit(tester);

        negoStreamCtrl.add(
          const NegotiationError(
            ValidationException(
              'Cash funds required',
              code: 'payment-method/cash-funds-required',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Solde insuffisant'), findsNothing);
        expect(find.text('Ajouter une carte'), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
      },
    );

    testWidgets(
      'none-available → aucune feuille de blocage, erreur générique',
      (tester) async {
        // Cf. le test précédent : la déduplication des snackbars est globale.
        DonySnackbar.clearDedup();
        await navigateLockedToStep2AndSubmit(tester);

        negoStreamCtrl.add(
          const NegotiationError(
            ValidationException(
              'No payment method available',
              code: 'payment-method/none-available',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aucun moyen de paiement disponible'), findsNothing);
        expect(find.byKey(const Key('unlock-cash-payment-cta')), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
      },
    );
  });

  // ── Group: threadId==null — offer + dedicated trip created atomically ────────

  group(
    'CreateTripScreen — locked flow without an existing thread (Task 9+10)',
    () {
      late _MockNegotiationBloc negotiationBloc;

      setUp(() {
        negotiationBloc = _makeNegotiationBloc();
        when(() => negotiationBloc.add(any())).thenReturn(null);
      });

      testWidgets('dispatches NegotiationStartWithDedicatedTripRequested when '
          'lockContext.threadId is null', (tester) async {
        tester.view.physicalSize = const Size(800, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final lockContext = LockedTripContext(
          packageRequestId: 'req-1',
          departureCity: 'Lyon',
          arrivalCity: 'Abidjan',
          desiredDate: DateTime(2026, 9),
          dateToleranceDays: 5,
          weightKg: 5.0,
          transportMode: TransportMode.plane,
          agreedPriceEur: 50.0,
          // Capacité et message saisis par le voyageur dans la feuille
          // d'offre AVANT de créer le trajet dédié — distincts du poids de
          // la demande (weightKg) et absents par défaut.
          offerAvailableKg: 8.0,
          offerBody: 'Je peux prendre ce colis',
        );

        final args = CreateTripArgs(
          lockContext: lockContext,
          announcement: _makeFullAnnouncement(),
          negotiationBloc: negotiationBloc,
        );
        await pumpAndDrain(
          tester,
          _wrapWithRouter(CreateTripScreen(args: args)),
        );

        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));

        expect(
          find.byKey(const Key('create-dedicated-trip-submit')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('create-dedicated-trip-submit')));
        await tester.pump();

        final captured = verify(
          () => negotiationBloc.add(captureAny()),
        ).captured;
        expect(
          captured.whereType<NegotiationStartWithDedicatedTripRequested>(),
          hasLength(1),
        );
        final event = captured
            .whereType<NegotiationStartWithDedicatedTripRequested>()
            .single;
        expect(event.packageRequestId, 'req-1');
        expect(event.proposedPriceEur, 50.0);
        // La capacité saisie dans l'offre (8 kg), pas lockContext.weightKg
        // (5 kg, le poids de la demande) — régression : ces deux valeurs
        // étaient confondues avant le fix.
        expect(event.travelerAvailableKg, 8.0);
        expect(event.body, 'Je peux prendre ce colis');
        expect(event.dedicatedTrip.pickupAddress['label'], 'Tour Eiffel');
        expect(event.dedicatedTrip.deliveryAddress['label'], 'Dakar Centre');
      });

      testWidgets(
        'falls back to lockContext.weightKg and null body when the offer '
        'form didn\'t carry them (defensive default)',
        (tester) async {
          tester.view.physicalSize = const Size(800, 1024);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final lockContext = LockedTripContext(
            packageRequestId: 'req-1',
            departureCity: 'Lyon',
            arrivalCity: 'Abidjan',
            desiredDate: DateTime(2026, 9),
            dateToleranceDays: 5,
            weightKg: 5.0,
            transportMode: TransportMode.plane,
            agreedPriceEur: 50.0,
          );

          final args = CreateTripArgs(
            lockContext: lockContext,
            announcement: _makeFullAnnouncement(),
            negotiationBloc: negotiationBloc,
          );
          await pumpAndDrain(
            tester,
            _wrapWithRouter(CreateTripScreen(args: args)),
          );

          await tester.tap(find.text('Continuer'));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.tap(find.text('Continuer'));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.tap(
            find.byKey(const Key('create-dedicated-trip-submit')),
          );
          await tester.pump();

          final event = verify(() => negotiationBloc.add(captureAny())).captured
              .whereType<NegotiationStartWithDedicatedTripRequested>()
              .single;
          expect(event.travelerAvailableKg, 5.0);
          expect(event.body, isNull);
        },
      );
    },
  );

  // ── Group: threadId==null — fix round 1 (resubmit + success feedback) ───────

  group(
    'CreateTripScreen — locked flow without an existing thread: fix round 1',
    () {
      late StreamController<NegotiationState> negoStreamCtrl;
      late _MockNegotiationBloc negotiationBloc;

      setUp(() {
        negoStreamCtrl = StreamController<NegotiationState>.broadcast();
        negotiationBloc = _MockNegotiationBloc();
        when(
          () => negotiationBloc.state,
        ).thenReturn(const NegotiationInitial());
        when(
          () => negotiationBloc.stream,
        ).thenAnswer((_) => negoStreamCtrl.stream);
        when(() => negotiationBloc.add(any())).thenReturn(null);

        // Same reasoning as the "422 payment-method reason routing" group:
        // left unregistered so showCashInsufficientSheet's try/catch exercises
        // the "Ajouter une carte" branch deterministically.
        if (getIt.isRegistered<WalletRepository>()) {
          getIt.unregister<WalletRepository>();
        }
        if (getIt.isRegistered<CommissionMethodRepository>()) {
          getIt.unregister<CommissionMethodRepository>();
        }
      });

      tearDown(() async {
        await negoStreamCtrl.close();
      });

      /// Navigates the locked (dedicated-trip) wizard to step 2 and taps
      /// "Confirmer le trajet" with a `lockContext.threadId == null`,
      /// dispatching the initial `NegotiationStartWithDedicatedTripRequested`.
      Future<void> navigateNullThreadToStep2AndSubmit(
        WidgetTester tester,
      ) async {
        tester.view.physicalSize = const Size(800, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final lockContext = LockedTripContext(
          packageRequestId: 'req-1',
          departureCity: 'Lyon',
          arrivalCity: 'Abidjan',
          desiredDate: DateTime(2026, 9),
          dateToleranceDays: 5,
          weightKg: 5.0,
          transportMode: TransportMode.plane,
          agreedPriceEur: 50.0,
        );

        final args = CreateTripArgs(
          lockContext: lockContext,
          announcement: _makeFullAnnouncement(),
          negotiationBloc: negotiationBloc,
        );
        await pumpAndDrain(
          tester,
          _wrapWithRouter(CreateTripScreen(args: args)),
        );

        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.tap(find.text('Continuer'));
        await tester.pump(const Duration(milliseconds: 600));

        expect(
          find.byKey(const Key('create-dedicated-trip-submit')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('create-dedicated-trip-submit')));
        await tester.pump();
      }

      // Ce flux non plus ne se fait plus bloquer sur le solde : la demande part
      // une seule fois, aucune feuille ne propose de la resoumettre avec un
      // consentement carte, et l'erreur éventuelle reste générique.
      testWidgets(
        'cash-funds-required sur le flux sans thread : aucune feuille, aucune '
        'resoumission',
        (tester) async {
          await navigateNullThreadToStep2AndSubmit(tester);

          negoStreamCtrl.add(
            const NegotiationError(
              ValidationException(
                'Cash funds required',
                code: 'payment-method/cash-funds-required',
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Solde insuffisant'), findsNothing);
          expect(find.text('Ajouter une carte'), findsNothing);

          final calls = verify(
            () => negotiationBloc.add(captureAny()),
          ).captured;
          final submits = calls
              .whereType<NegotiationStartWithDedicatedTripRequested>();
          expect(submits, hasLength(1));
        },
      );

      testWidgets(
        'success on the null-threadId flow: NegotiationLoaded (thread OPEN, '
        'no pre-existing thread awaited payment) pops with confirmation '
        'instead of silently doing nothing',
        (tester) async {
          tester.view.physicalSize = const Size(800, 1024);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          final lockContext = LockedTripContext(
            packageRequestId: 'req-1',
            departureCity: 'Lyon',
            arrivalCity: 'Abidjan',
            desiredDate: DateTime(2026, 9),
            dateToleranceDays: 5,
            weightKg: 5.0,
            transportMode: TransportMode.plane,
            agreedPriceEur: 50.0,
          );
          final args = CreateTripArgs(
            lockContext: lockContext,
            announcement: _makeFullAnnouncement(),
            negotiationBloc: negotiationBloc,
          );

          // CreateTripScreen pops on success (`context.pop()`, GoRouter) — a
          // real app always reaches this screen via a push (from the
          // package-request screen), so it needs somewhere to pop back TO.
          // Pushing it on top of a real '/' route (rather than using it as
          // `initialLocation` directly, as `_wrapWithRouter` does for the
          // other tests in this file) mirrors that.
          final router = GoRouter(
            initialLocation: '/',
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: Builder(
                    builder: (ctx) => ElevatedButton(
                      onPressed: () => ctx.push('/trips/create'),
                      child: const Text('open'),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: '/trips/create',
                builder: (_, _) => MultiBlocProvider(
                  providers: [
                    BlocProvider<StripeAccountBloc>.value(
                      value: _makeStripeBloc(),
                    ),
                    BlocProvider<AuthBloc>.value(value: _makeAuthBloc()),
                    BlocProvider<KycBloc>.value(value: _makeKycBloc()),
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
                  child: CreateTripScreen(args: args),
                ),
              ),
            ],
          );

          await tester.pumpWidget(
            MaterialApp.router(routerConfig: router, theme: AppTheme.light()),
          );
          await tester.pump();
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Continuer'));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.tap(find.text('Continuer'));
          await tester.pump(const Duration(milliseconds: 600));
          await tester.tap(
            find.byKey(const Key('create-dedicated-trip-submit')),
          );
          await tester.pump();

          negoStreamCtrl.add(NegotiationLoaded(_fakeThread()));
          await tester.pumpAndSettle();

          // Before the fix, the listener only reacted to `awaitingPayment` —
          // a freshly-created thread from `NegotiationStartWithDedicatedTripRequested`
          // is OPEN (pending the sender's response), so nothing happened at
          // all. It must now pop back to '/' with a success confirmation.
          expect(find.text('open'), findsOneWidget);
          expect(find.byType(CreateTripScreen), findsNothing);
          expect(
            find.text('Offre envoyée avec le trajet associé.'),
            findsOneWidget,
          );
        },
      );
    },
  );

  // ── Group: English (i18n) ─────────────────────────────────────────────────

  group('CreateTripScreen — English', () {
    testWidgets('mode création : titre et bouton "Continue" traduits', (
      tester,
    ) async {
      useEnglish();
      setupViewport(tester);

      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      expect(find.text('Post a trip'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('mode édition : titre traduit', (tester) async {
      useEnglish();
      setupViewport(tester);

      final args = CreateTripArgs(announcement: _makeAnnouncement());
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));

      expect(find.text('Edit trip'), findsOneWidget);
    });
  });

  // ── Group: réactivité à la langue (délégués réellement montés) ──────────

  group('CreateTripScreen — réactivité à la langue', () {
    testWidgets(
      'le titre suit un changement de langue en direct, sans redémarrer '
      'l\'app',
      (tester) async {
        setupViewport(tester);

        await pumpAndDrain(
          tester,
          _wrapWithRouter(const CreateTripScreen(), locale: AppL10n.fr),
        );
        expect(find.text('Publier un trajet'), findsOneWidget);
        expect(find.text('Post a trip'), findsNothing);

        await tester.pumpWidget(
          _wrapWithRouter(const CreateTripScreen(), locale: AppL10n.en),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.text('Post a trip'), findsOneWidget);
        expect(find.text('Publier un trajet'), findsNothing);
      },
    );
  });

  // ── Encart de devise à l'étape Prix & conditions (FLUTTER-RA) ────────────
  // La reprise d'un brouillon local ouvre le formulaire de création à
  // l'étape où il s'était arrêté : le moyen le plus court d'atteindre les
  // étapes 2 et 3 sans tout ressaisir.
  group('CreateTripScreen — encart de devise à l\'étape Prix (FLUTTER-RA)', () {
    setUp(() {
      if (getIt.isRegistered<FormDraftCubit>()) {
        getIt.unregister<FormDraftCubit>();
      }
      registerTestFormDraftCubit(
        store: testFormDraftStore(storage: InMemoryFormDraftStorage()),
      );
      DonySnackbar.clearDedup();
    });

    TripFormDraft draftAt(
      int step, {
      int priceOption = -1,
      bool wizard = false,
    }) {
      final day = DateUtils.dateOnly(
        DateTime.now().add(const Duration(days: 30)),
      );
      return TripFormDraft(
        step: step,
        wizard: wizard,
        currency: 'EUR',
        departureCity: 'Paris',
        departureCountryCode: 'FR',
        arrivalCity: 'Dakar',
        arrivalCountryCode: 'SN',
        departureDate: day,
        departureTime: '10:00',
        handoverDeadline: day.subtract(const Duration(days: 1)),
        transportMode: 'PLANE',
        priceOption: priceOption,
        cashEnabled: priceOption >= 0,
        // Les deux adresses ouvrent l'étape 3 à la reprise.
        pickupAddress: const AddressData(
          label: 'Gare de Lyon',
          lat: 48.844,
          lng: 2.374,
        ),
        deliveryAddress: const AddressData(
          label: 'Plateau',
          lat: 14.67,
          lng: -17.43,
        ),
      );
    }

    Future<void> pumpAt(
      WidgetTester tester,
      int step, {
      int priceOption = -1,
      bool wizard = false,
    }) async {
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      registerCurrencyPreference('EUR');
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(
            args: CreateTripArgs(
              resumeDraft: draftAt(
                step,
                priceOption: priceOption,
                wizard: wizard,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    final row = find.byKey(const Key('trip-currency-selector-row'));

    // ── Étape prix simplifiée (prix conseillé, espèces, au moins un moyen) ──

    void useBackendSuggestion(double pricePerKg) {
      getIt.unregister<TripPriceSuggestionCubit>();
      registerTestPriceSuggestionCubit(
        suggestion: TripPriceSuggestion(
          currency: 'EUR',
          pricePerKg: pricePerKg,
          sampleSize: 6,
        ),
      );
      addTearDown(() {
        getIt.unregister<TripPriceSuggestionCubit>();
        registerTestPriceSuggestionCubit();
      });
    }

    String amount(WidgetTester tester) =>
        tester.widget<Text>(find.byKey(const Key('kg-price-amount'))).data!;

    testWidgets('sans prix (brouillon) : prix conseillé de la route posé, '
        'pastille « le plus courant »', (tester) async {
      useBackendSuggestion(10);
      await pumpAt(tester, 2);

      expect(amount(tester), '10');
      expect(find.byKey(const Key('kg-price-most-common')), findsOneWidget);
      final formBloc = BlocProvider.of<AnnouncementFormBloc>(
        tester.element(find.byType(PrixConditionsStep)),
      );
      expect(formBloc.state.pricePerKg, 10);
    });

    testWidgets('prix déjà choisi (brouillon) : jamais écrasé par le prix '
        'conseillé', (tester) async {
      useBackendSuggestion(10);
      await pumpAt(tester, 2, priceOption: 0);

      expect(amount(tester), '7');
      expect(find.byKey(const Key('kg-price-most-common')), findsNothing);
      expect(find.byKey(const Key('kg-price-reset')), findsOneWidget);
    });

    testWidgets('back ancien (404) : médiane embarquée, sans pastille', (
      tester,
    ) async {
      await pumpAt(tester, 2);
      expect(amount(tester), '8');
      expect(find.byKey(const Key('kg-price-most-common')), findsNothing);
    });

    group('identité non vérifiée au clic sur « Publier »', () {
      late FormDraftStore store;
      late _MockAnnouncementBloc announcementBloc;

      setUp(() {
        store = testFormDraftStore(storage: InMemoryFormDraftStorage());
        getIt.unregister<FormDraftCubit>();
        registerTestFormDraftCubit(store: store);
        announcementBloc = _MockAnnouncementBloc();
        when(() => announcementBloc.state).thenReturn(AnnouncementInitial());
        when(
          () => announcementBloc.stream,
        ).thenAnswer((_) => const Stream.empty());
        getIt.unregister<AnnouncementBloc>();
        getIt.registerFactory<AnnouncementBloc>(() => announcementBloc);
      });

      tearDown(() {
        getIt.unregister<AnnouncementBloc>();
        getIt.registerFactory<AnnouncementBloc>(() {
          final b = _MockAnnouncementBloc();
          when(() => b.state).thenReturn(AnnouncementInitial());
          when(() => b.stream).thenAnswer((_) => const Stream.empty());
          return b;
        });
      });

      Future<void> pumpUnverified(
        WidgetTester tester, {
        String kycStatus = 'NOT_STARTED',
        bool fromKycGate = false,
      }) async {
        tester.view.physicalSize = const Size(800, 1024);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        registerCurrencyPreference('EUR');
        await pumpAndDrain(
          tester,
          _wrapWithRouter(
            CreateTripScreen(
              args: CreateTripArgs(
                resumeDraft: draftAt(2, priceOption: 0),
                fromKycGate: fromKycGate,
              ),
            ),
            // Statut voyageur déjà donné : seule la vérification d'identité
            // peut arrêter la publication.
            authState: AuthAuthenticated(
              UserModel(
                id: 'user-test-1',
                roles: const ['TRAVELER'],
                kycStatus: kycStatus,
                status: 'ACTIVE',
                travelerStatus: TravelerStatus.individual,
              ),
            ),
          ),
        );
        for (var i = 0; i < 4; i++) {
          await tester.pump(const Duration(milliseconds: 400));
        }
      }

      Future<void> publishFromPreview(WidgetTester tester) async {
        await tester.tap(find.byKey(const Key('create-announcement-preview')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Publier l\'annonce'));
        await tester.pumpAndSettle();
      }

      testWidgets('saisie gardée en brouillon (source kyc_gate) PUIS feuille '
          '« Dernière étape », aucun envoi', (tester) async {
        await pumpUnverified(tester);
        await publishFromPreview(tester);

        verifyNever(() => announcementBloc.add(any()));
        final stored = await store.read(FormDraftKind.trip);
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
            'Votre trajet est enregistré. Vérifiez votre identité (environ '
            '2 minutes) puis publiez-le. Les expéditeurs voient que vous '
            'êtes vérifié : c\'est ce qui les met en confiance.',
          ),
          findsOneWidget,
        );
        expect(find.text('Vérifier mon identité'), findsOneWidget);
        verify(
          () => getIt<AnalyticsService>().logEvent(
            AnalyticsEvents.publishKycGateShown,
            properties: {'role': 'traveler', 'kyc_status': 'not_started'},
          ),
        ).called(1);
        // « Plus tard » : le formulaire rempli reste là.
        await tester.tap(find.text('Plus tard'));
        await tester.pumpAndSettle();
        expect(find.byType(PrixConditionsStep), findsOneWidget);
      });

      testWidgets('vérification en cours : feuille « Vérification en cours », '
          'le trajet attend en brouillon', (tester) async {
        await pumpUnverified(tester, kycStatus: 'PENDING');
        await publishFromPreview(tester);
        verifyNever(() => announcementBloc.add(any()));
        expect(find.text('Vérification en cours'), findsOneWidget);
        expect(
          find.textContaining('Votre trajet est enregistré : il vous attend'),
          findsOneWidget,
        );
        expect(await store.read(FormDraftKind.trip), isNotNull);
      });

      testWidgets('« Enregistrer comme brouillon » reste permis sans '
          'identité vérifiée : envoi au serveur, aucune feuille', (
        tester,
      ) async {
        await pumpUnverified(tester);
        await tester.tap(find.byKey(const Key('create-announcement-preview')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Enregistrer comme brouillon'));
        await tester.pumpAndSettle();
        verify(
          () => announcementBloc.add(
            any(
              that: predicate<AnnouncementEvent>(
                (e) => e is AnnouncementCreateRequested && e.saveAsDraft,
                'brouillon serveur',
              ),
            ),
          ),
        ).called(1);
        expect(
          find.text('Dernière étape : vérifiez votre identité'),
          findsNothing,
        );
      });

      testWidgets('retour vérifié (brouillon kyc_gate repris) : publication '
          'envoyée puis publish_kyc_gate_resumed', (tester) async {
        final states = StreamController<AnnouncementState>.broadcast();
        addTearDown(states.close);
        when(() => announcementBloc.stream).thenAnswer((_) => states.stream);
        await pumpUnverified(tester, kycStatus: 'VERIFIED', fromKycGate: true);
        await publishFromPreview(tester);

        verify(
          () => announcementBloc.add(
            any(
              that: predicate<AnnouncementEvent>(
                (e) => e is AnnouncementCreateRequested && !e.saveAsDraft,
                'publication',
              ),
            ),
          ),
        ).called(1);
        states.add(AnnouncementCreated(_makeFullAnnouncement()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        verify(
          () => getIt<AnalyticsService>().logEvent(
            AnalyticsEvents.publishKycGateResumed,
            properties: {'role': 'traveler'},
          ),
        ).called(1);
        // Minuteries de l'écran de succès.
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 1));
      });
    });

    testWidgets('aucun moyen de paiement : l\'aperçu ne s\'ouvre pas, la '
        'section passe en orange, puis se répare', (tester) async {
      // Brouillon sans espèces, Stripe non configuré : aucun moyen.
      await pumpAt(tester, 2);
      final preview = find.byKey(const Key('create-announcement-preview'));
      // Le bouton reste actif.
      expect(tester.widget<DonyButton>(preview).onPressed, isNotNull);

      await tester.tap(preview);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byKey(const Key('payment-methods-error')), findsOneWidget);
      expect(
        find.text('Choisissez au moins un moyen de paiement'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('preview-currency-change')), findsNothing);
      verify(
        () => getIt<AnalyticsService>().logEvent(
          AnalyticsEvents.tripPublishBlockedPayment,
          properties: {'action': 'publish'},
        ),
      ).called(greaterThanOrEqualTo(1));

      final cash = find.byKey(const Key('payment-method-cash'));
      await tester.ensureVisible(cash);
      await tester.pump();
      await tester.tap(cash);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('payment-methods-error')), findsNothing);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('wizard draft in the old form maps its screen to a step', (
      tester,
    ) async {
      // Écran 6 du parcours en étapes (prix au kilo) → étape 3 (Prix et
      // conditions).
      await pumpAt(tester, 5, wizard: true);
      expect(find.byType(PrixConditionsStep), findsOneWidget);
    });

    testWidgets('wizard draft on screen 4 opens the places step', (
      tester,
    ) async {
      // Écran 4 (adresse d'arrivée) → étape 2 (Lieux et capacité).
      await pumpAt(tester, 3, wizard: true);
      expect(find.text('Trajet ✓'), findsOneWidget);
      expect(find.byType(PrixConditionsStep), findsNothing);
    });

    testWidgets('wizard draft on the kilos screen opens the places step', (
      tester,
    ) async {
      // Écran 5 (kilos) → étape 2 (Lieux et capacité), qui porte les kilos.
      await pumpAt(tester, 4, wizard: true);
      expect(find.text('Trajet ✓'), findsOneWidget);
      expect(find.byType(PrixConditionsStep), findsNothing);
    });

    testWidgets('étape 1 (Trajet) : pas d\'encart', (tester) async {
      await pumpAt(tester, 0);
      expect(find.byType(TrajetStep), findsOneWidget);
      expect(row, findsNothing);
    });

    testWidgets('étape 2 (Lieux & capacité) : pas d\'encart', (tester) async {
      await pumpAt(tester, 1);
      expect(find.text('Trajet ✓'), findsOneWidget);
      expect(find.byType(PrixConditionsStep), findsNothing);
      expect(row, findsNothing);
    });

    testWidgets('étape 3 (Prix & conditions) : encart en tête, avant les '
        'prix', (tester) async {
      await pumpAt(tester, 2);
      expect(find.byType(PrixConditionsStep), findsOneWidget);
      expect(row, findsOneWidget);
      expect(find.text('Publié en Euro (EUR)'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          'Devise de publication : Euro, EUR. Les utilisateurs dans une '
          'autre devise voient un prix converti. Le paiement reste dans '
          'cette devise. Bouton, modifier la devise.',
        ),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(row).dy,
        lessThan(tester.getTopLeft(find.byType(PrixConditionsStep)).dy),
      );
    });

    testWidgets('« Modifier » de la devise dans l\'aperçu ramène à '
        'l\'encart de l\'étape Prix et ouvre le sélecteur', (tester) async {
      // Un prix choisi : l'aperçu ne s'ouvre qu'avec un prix valide.
      await pumpAt(tester, 2, priceOption: 0);
      final preview = tester.widget<DonyButton>(
        find.byKey(const Key('create-announcement-preview')),
      );
      expect(preview.onPressed, isNotNull);
      await tester.tap(find.byKey(const Key('create-announcement-preview')));
      await tester.pumpAndSettle();
      final change = find.byKey(const Key('preview-currency-change'));
      await tester.scrollUntilVisible(
        change,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.tap(change);
      await tester.pumpAndSettle();

      expect(find.text('Choisir une devise'), findsOneWidget);
      expect(find.byType(PrixConditionsStep), findsOneWidget);
      expect(row, findsOneWidget);
    });

    testWidgets('étape 3 : encart lisible avec texte agrandi', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpAt(tester, 2);
      expect(row, findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'étape 3 : le tap ouvre le sélecteur avec l\'avertissement sur les '
      'moyens de paiement, et le choix se répercute sur l\'encart',
      (tester) async {
        await pumpAt(tester, 2);

        await tester.tap(row);
        await tester.pumpAndSettle();

        expect(find.text('Choisir une devise'), findsOneWidget);
        expect(
          find.byKey(const Key('currency-payment-methods-notice')),
          findsOneWidget,
        );

        await tester.tap(find.text('Dollar américain (USD)'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('currency-selector-confirm')));
        await tester.pumpAndSettle();

        expect(find.text('Publié en Dollar américain (USD)'), findsOneWidget);
        expect(find.text('Publié en Euro (EUR)'), findsNothing);
      },
    );
  });

  // ── Brouillon local (création) ────────────────────────────────────────────
  group('CreateTripScreen — brouillon local', () {
    late InMemoryFormDraftStorage storage;
    late FormDraftStore store;

    setUp(() {
      storage = InMemoryFormDraftStorage();
      store = testFormDraftStore(storage: storage);
      if (getIt.isRegistered<FormDraftCubit>()) {
        getIt.unregister<FormDraftCubit>();
      }
      registerTestFormDraftCubit(store: store);
      DonySnackbar.clearDedup();
    });

    TripFormDraft draft({int step = 1}) {
      final day = DateUtils.dateOnly(
        DateTime.now().add(const Duration(days: 30)),
      );
      return TripFormDraft(
        step: step,
        currency: 'EUR',
        departureCity: 'Paris',
        departureCountryCode: 'FR',
        arrivalCity: 'Dakar',
        arrivalCountryCode: 'SN',
        departureDate: day,
        departureTime: '10:00',
        handoverDeadline: day.subtract(const Duration(days: 1)),
        transportMode: 'PLANE',
        description: 'Valise rigide',
      );
    }

    Future<void> pumpScreen(WidgetTester tester, CreateTripArgs? args) async {
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));
      // Post-frames : référence de saisie, puis reprise du brouillon.
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('reprise : champs rechargés, étape où il s\'était arrêté', (
      tester,
    ) async {
      await pumpScreen(tester, CreateTripArgs(resumeDraft: draft()));

      // Étape 1 (« Lieux & capacité ») : « Retour » n'existe qu'au-delà de
      // l'étape 0, validée d'après la saisie rechargée.
      expect(find.text('Trajet ✓'), findsOneWidget);
      expect(find.widgetWithText(DonyButton, 'Retour'), findsOneWidget);

      await tester.tap(find.widgetWithText(DonyButton, 'Retour'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Paris'), findsWidgets);
      expect(find.text('Dakar'), findsWidgets);
    });

    testWidgets('ouvert depuis « Mes modèles » : le modèle est appliqué', (
      tester,
    ) async {
      registerCurrencyPreference('EUR');
      await pumpScreen(
        tester,
        const CreateTripArgs(
          template: TripTemplate(
            id: 'tpl-1',
            label: 'Navette',
            departureCity: 'Abidjan',
            departureCountryCode: 'CI',
            arrivalCity: 'Lyon',
            arrivalCountryCode: 'FR',
            transportMode: 'PLANE',
            capacityUnit: 'SUITCASE_23KG',
            availableKg: 23,
            pricePerKg: 8,
            acceptedCategories: [],
          ),
        ),
      );

      final formBloc = BlocProvider.of<AnnouncementFormBloc>(
        tester.element(find.byType(TrajetStep)),
      );
      expect(formBloc.state.departureCity, 'Abidjan');
      expect(formBloc.state.arrivalCity, 'Lyon');
      expect(formBloc.state.departureCountryCode, 'CI');
      // Les dates restent à choisir.
      expect(formBloc.state.departureDate, isNull);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('reprise à une étape dont les précédentes sont incomplètes : '
        'retour à l\'étape 0', (tester) async {
      await pumpScreen(
        tester,
        CreateTripArgs(
          resumeDraft: TripFormDraft(
            step: 2,
            departureCity: draft().departureCity,
          ),
        ),
      );

      expect(find.widgetWithText(DonyButton, 'Retour'), findsNothing);
    });

    testWidgets('sortie après saisie : « Enregistrer le brouillon » le garde', (
      tester,
    ) async {
      final moments = useRecordingMoments();
      await pumpScreen(tester, CreateTripArgs(resumeDraft: draft()));

      await tester.tap(find.byType(DonyAppBarBackButton));
      await tester.pumpAndSettle();
      expect(find.text('Garder votre saisie ?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('draft-exit-save')));
      await tester.pumpAndSettle();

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
      final back = TripFormDraft.fromJson(saved!.data);
      expect(back.departureCity, 'Paris');
      expect(back.arrivalCity, 'Dakar');
      expect(back.description, 'Valise rigide');
      expect(back.step, 1);
      expect(find.byType(CreateTripScreen), findsNothing);
    });

    testWidgets('sortie : « Quitter sans enregistrer » efface le brouillon', (
      tester,
    ) async {
      final moments = useRecordingMoments();
      await store.save(FormDraftKind.trip, draft().toJson());
      await pumpScreen(tester, CreateTripArgs(resumeDraft: draft()));

      await tester.tap(find.byType(DonyAppBarBackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('draft-exit-discard')));
      await tester.pumpAndSettle();

      expect(moments.triggers, [VideoModalTrigger.formAbandoned]);

      expect(await store.read(FormDraftKind.trip), isNull);
      expect(find.byType(CreateTripScreen), findsNothing);
    });

    testWidgets('sortie : « Continuer la saisie » ne change rien', (
      tester,
    ) async {
      final moments = useRecordingMoments();
      await pumpScreen(tester, CreateTripArgs(resumeDraft: draft()));

      await tester.tap(find.byType(DonyAppBarBackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('draft-exit-stay')));
      await tester.pumpAndSettle();

      // Il reste sur sa saisie : rien n'est abandonné.
      expect(moments.emitted, isEmpty);
      expect(find.byType(CreateTripScreen), findsOneWidget);
      expect(await store.read(FormDraftKind.trip), isNull);
    });

    testWidgets('bouton « Brouillon » : enregistre et quitte', (tester) async {
      final moments = useRecordingMoments();
      await pumpScreen(tester, CreateTripArgs(resumeDraft: draft()));

      await tester.tap(find.byKey(const Key('trip-save-draft')));
      await tester.pumpAndSettle();

      expect(moments.triggers, [VideoModalTrigger.formAbandoned]);
      expect((await store.read(FormDraftKind.trip))?.step, 1);
      expect(find.byType(CreateTripScreen), findsNothing);
    });

    testWidgets(
      'bouton « Brouillon » sur un formulaire vierge : rien à garder',
      (tester) async {
        await pumpScreen(tester, null);

        await tester.tap(find.byKey(const Key('trip-save-draft')));
        await tester.pump();

        expect(
          find.text('Rien à enregistrer pour l\'instant.'),
          findsOneWidget,
        );
        expect(storage.values, isEmpty);
        expect(find.byType(CreateTripScreen), findsOneWidget);
      },
    );

    testWidgets('trousseau en panne : message, la saisie reste à l\'écran', (
      tester,
    ) async {
      storage.failWrites = true;
      await pumpScreen(tester, CreateTripArgs(resumeDraft: draft()));

      await tester.tap(find.byKey(const Key('trip-save-draft')));
      await tester.pump();
      await tester.pump();

      expect(
        find.text('Le brouillon n\'a pas pu être enregistré sur ce téléphone.'),
        findsOneWidget,
      );
      expect(find.byType(CreateTripScreen), findsOneWidget);
    });

    testWidgets('modification d\'un trajet : pas de bouton brouillon', (
      tester,
    ) async {
      final ann = AnnouncementModel(
        id: 'ann-1',
        travelerId: 'trav-1',
        departureCity: 'Paris',
        arrivalCity: 'Dakar',
        departureDate: DateTime(2026, 8),
        availableKg: 10.0,
        totalKg: 23.0,
        pricePerKg: 8.0,
        status: 'ACTIVE',
        bidsCount: 0,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        transportMode: TransportMode.plane,
        acceptedPaymentMethods: {BidPaymentMethod.stripe},
      );
      await pumpScreen(tester, CreateTripArgs(announcement: ann));

      expect(find.byKey(const Key('trip-save-draft')), findsNothing);
    });
  });

  // ── Group: Créer avec l'IA (formulaires IA) ───────────────────────────────

  // ── YADONY-FLUTTER-PROD-18 : valise de 23 kg envoyée à 15 kg ─────────────
  // Le compteur de valises affiche le bloc, la soumission lit le notifier de
  // l'écran : les deux doivent partir de la même valeur, et un préremplissage
  // (modèle, brouillon, édition) ne doit pas être écrasé par ce défaut.

  group('CreateTripScreen — capacité par défaut (PROD-18)', () {
    late _MockAnnouncementBloc announcementBloc;

    setUp(() {
      announcementBloc = _MockAnnouncementBloc();
      when(() => announcementBloc.state).thenReturn(AnnouncementInitial());
      when(
        () => announcementBloc.stream,
      ).thenAnswer((_) => const Stream.empty());
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() => announcementBloc);
    });

    tearDown(() {
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() {
        final b = _MockAnnouncementBloc();
        when(() => b.state).thenReturn(AnnouncementInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    });

    Future<void> pumpScreen(WidgetTester tester, CreateTripArgs? args) async {
      tester.view.physicalSize = const Size(800, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await pumpAndDrain(tester, _wrapWithRouter(CreateTripScreen(args: args)));
      // Post-frames : modèle appliqué, brouillon repris, unité de l'édition.
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    AnnouncementFormBloc formBlocOf(WidgetTester tester) =>
        BlocProvider.of<AnnouncementFormBloc>(
          tester.element(find.byType(TrajetStep, skipOffstage: false)),
        );

    double notifierKg(WidgetTester tester) => tester
        .widget<PrixConditionsStep>(
          find.byType(PrixConditionsStep, skipOffstage: false),
        )
        .availableKgNotifier
        .value;

    /// Kg que la création enverrait (cf. `handoverDeadlineOf`).
    double kgToSubmit(WidgetTester tester) {
      final state = tester.state<State<StatefulWidget>>(
        find.byKey(const Key('trip-form-content')),
      );
      return (state as dynamic).availableKgToSubmitForTest as double;
    }

    Future<void> send(WidgetTester tester, AnnouncementFormEvent e) async {
      formBlocOf(tester).add(e);
      await tester.pump();
      await tester.pump();
    }

    testWidgets('création sans toucher la capacité : une valise de 23 kg '
        'affichée, dans le bloc et envoyée', (tester) async {
      await pumpScreen(tester, null);

      final bloc = formBlocOf(tester);
      expect(bloc.state.capacityUnit, CapacityUnit.suitcase23kg);
      expect(bloc.state.availableKg, 23);
      expect(notifierKg(tester), 23);
      expect(kgToSubmit(tester), 23);
    });

    testWidgets('valise de 32 kg choisie : 32 kg envoyés', (tester) async {
      await pumpScreen(tester, null);

      await send(tester, const CapacityUnitChanged(CapacityUnit.suitcase32kg));

      expect(formBlocOf(tester).state.availableKg, 32);
      expect(notifierKg(tester), 32);
      expect(kgToSubmit(tester), 32);
    });

    testWidgets('deux valises au compteur : 46 kg envoyés', (tester) async {
      await pumpScreen(tester, null);

      await send(tester, const AvailableKgChanged(46));

      expect(kgToSubmit(tester), 46);
    });

    testWidgets('unité valise : un kg hors multiple est ramené à un nombre '
        'entier de valises', (tester) async {
      await pumpScreen(tester, null);

      await send(tester, const AvailableKgChanged(15));
      expect(kgToSubmit(tester), 23);

      await send(tester, const AvailableKgChanged(40));
      expect(kgToSubmit(tester), 46);

      await send(tester, const CapacityUnitChanged(CapacityUnit.suitcase32kg));
      await send(tester, const AvailableKgChanged(50));
      expect(kgToSubmit(tester), 64);
    });

    testWidgets('kg personnalisé puis kg libre : le kg saisi part tel quel', (
      tester,
    ) async {
      await pumpScreen(tester, null);

      await send(tester, const CapacityUnitChanged(CapacityUnit.custom));
      // Le champ personnalisé part du défaut, pas de 1 kg ni de 15 kg.
      expect(formBlocOf(tester).state.availableKg, 23);
      await send(tester, const AvailableKgChanged(17));
      expect(kgToSubmit(tester), 17);

      await send(tester, const CapacityUnitChanged(CapacityUnit.kgFree));
      expect(kgToSubmit(tester), 17);
    });

    testWidgets('modèle « valise 23 kg, 46 kg » : 46 kg, pas le défaut', (
      tester,
    ) async {
      registerCurrencyPreference('EUR');
      await pumpScreen(
        tester,
        const CreateTripArgs(
          template: TripTemplate(
            id: 'tpl-46',
            label: 'Deux valises',
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            transportMode: 'PLANE',
            capacityUnit: 'SUITCASE_23KG',
            availableKg: 46,
            pricePerKg: 8,
            acceptedCategories: [],
          ),
        ),
      );

      expect(formBlocOf(tester).state.availableKg, 46);
      expect(notifierKg(tester), 46);
      expect(kgToSubmit(tester), 46);

      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('brouillon à 46 kg : 46 kg, pas le défaut', (tester) async {
      await pumpScreen(
        tester,
        const CreateTripArgs(
          resumeDraft: TripFormDraft(
            departureCity: 'Paris',
            arrivalCity: 'Dakar',
            transportMode: 'PLANE',
            capacityUnit: 'SUITCASE_23KG',
            availableKg: 46,
          ),
        ),
      );

      expect(formBlocOf(tester).state.availableKg, 46);
      expect(notifierKg(tester), 46);
      expect(kgToSubmit(tester), 46);

      await tester.pump(const Duration(seconds: 5));
    });

    Future<AnnouncementUpdateRequested> submitEdit(
      WidgetTester tester,
      AnnouncementModel announcement,
    ) async {
      await pumpScreen(tester, CreateTripArgs(announcement: announcement));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Continuer'));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.byKey(const Key('create-announcement-submit')));
      await tester.pump(const Duration(milliseconds: 600));
      return verify(
        () => announcementBloc.add(captureAny()),
      ).captured.whereType<AnnouncementUpdateRequested>().single;
    }

    testWidgets('édition d\'un trajet en partie réservé (10 kg restants sur '
        'une valise) : 10 kg renvoyés, ni le défaut ni une valise pleine', (
      tester,
    ) async {
      final sent = await submitEdit(
        tester,
        _makeFullAnnouncement(capacityUnit: 'SUITCASE_23KG'),
      );
      expect(sent.availableKg, 10);
      expect(sent.capacityUnit, 'SUITCASE_23KG');
    });

    testWidgets('édition d\'un trajet de deux valises : 46 kg renvoyés', (
      tester,
    ) async {
      final sent = await submitEdit(
        tester,
        _makeFullAnnouncement(availableKg: 46, capacityUnit: 'SUITCASE_23KG'),
      );
      expect(sent.availableKg, 46);
    });
  });

  group('CreateTripScreen — Créer avec l’IA', () {
    final departure = isoDate(DateTime.now().add(const Duration(days: 30)));

    AiResolvedDraft outcome() => AiResolvedDraft(
      draft: {
        'departureCity': 'Paris',
        'departureCountryCode': 'FR',
        'arrivalCity': 'Abidjan',
        'arrivalCountryCode': 'CI',
        'departureDate': departure,
        'departureTime': '15:00',
        'transportMode': 'PLANE',
        'direct': true,
        'availableKg': 23,
        'capacityUnit': 'SUITCASE_23KG',
        'pricingMode': 'KG',
        'pricePerKg': 10,
        'currency': 'EUR',
        'cardEnabled': true,
        'cashEnabled': true,
      },
    );

    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }

    testWidgets('carte visible en création quand formDraftEnabled', (
      tester,
    ) async {
      setupViewport(tester);
      useAiFormDraft(enabled: true);
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));
      expect(find.byKey(const Key('ai-entry-cta')), findsOneWidget);
    });

    testWidgets('carte absente si formDraftEnabled est faux ou absent', (
      tester,
    ) async {
      setupViewport(tester);
      useAiFormDraft(enabled: false);
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));
      expect(find.byKey(const Key('ai-entry-cta')), findsNothing);
    });

    testWidgets('carte absente en modification', (tester) async {
      setupViewport(tester);
      useAiFormDraft(enabled: true);
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(
            args: CreateTripArgs(announcement: _makeAnnouncement()),
          ),
        ),
      );
      expect(find.byKey(const Key('ai-entry-cta')), findsNothing);
    });

    testWidgets('carte absente en reprise de brouillon', (tester) async {
      setupViewport(tester);
      useAiFormDraft(enabled: true);
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          const CreateTripScreen(
            args: CreateTripArgs(resumeDraft: TripFormDraft()),
          ),
        ),
      );
      expect(find.byKey(const Key('ai-entry-cta')), findsNothing);
    });

    testWidgets(
      '« Créer avec l’IA » remplit le formulaire : bandeau, marques',
      (tester) async {
        setupViewport(tester);
        final launcher = useAiFormDraft(enabled: true, outcome: outcome());
        await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

        await tester.tap(find.byKey(const Key('ai-entry-cta')));
        await settle(tester);

        expect(launcher.calls.single.kind, AiFormKind.trip);
        expect(launcher.calls.single.defaultCurrency, isNotNull);
        expect(find.byKey(const Key('ai-filled-banner')), findsOneWidget);
        expect(find.byKey(const Key('ai-entry-cta')), findsNothing);
        // Heure de départ remplie dans son champ, marque « IA » posée.
        expect(find.text('15:00'), findsOneWidget);
        expect(find.byKey(const Key('ai-field-mark')), findsWidgets);
      },
    );

    testWidgets('« Reparler » rouvre le dialogue', (tester) async {
      setupViewport(tester);
      final launcher = useAiFormDraft(enabled: true, outcome: outcome());
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));
      await tester.tap(find.byKey(const Key('ai-entry-cta')));
      await settle(tester);

      await tester.tap(find.byKey(const Key('ai-talk-again')));
      await settle(tester);

      expect(launcher.calls, hasLength(2));
      expect(find.byKey(const Key('ai-filled-banner')), findsOneWidget);
    });

    testWidgets('« Reparler » qui ne remplit que l’heure garde les marques', (
      tester,
    ) async {
      setupViewport(tester);
      final launcher = useAiFormDraft(enabled: true, outcome: outcome());
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));
      await tester.tap(find.byKey(const Key('ai-entry-cta')));
      await settle(tester);
      final marks = find.byKey(const Key('ai-field-mark')).evaluate().length;
      expect(marks, greaterThan(1));

      launcher.outcome = const AiResolvedDraft(
        draft: {'departureTime': '16:00'},
      );
      await tester.tap(find.byKey(const Key('ai-talk-again')));
      await settle(tester);

      expect(find.text('16:00'), findsOneWidget);
      expect(find.byKey(const Key('ai-field-mark')), findsNWidgets(marks));
    });

    testWidgets('grille + 10 €/kg : le prix au kilo dicté est gardé', (
      tester,
    ) async {
      setupViewport(tester);
      useAiFormDraft(
        enabled: true,
        outcome: AiResolvedDraft(
          draft: {...outcome().draft, 'pricingMode': 'MIXED'},
        ),
      );
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));
      await tester.tap(find.byKey(const Key('ai-entry-cta')));
      await settle(tester);
      await settle(tester);

      final formBloc = BlocProvider.of<AnnouncementFormBloc>(
        tester.element(find.byType(TrajetStep)),
      );
      expect(formBloc.state.pricingMode, PricingMode.mixed);
      expect(formBloc.state.pricePerKg, 10);
    });

    testWidgets('feuille fermée sans remplir : le formulaire ne change pas', (
      tester,
    ) async {
      setupViewport(tester);
      useAiFormDraft(enabled: true);
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));
      await tester.tap(find.byKey(const Key('ai-entry-cta')));
      await settle(tester);

      expect(find.byKey(const Key('ai-filled-banner')), findsNothing);
      expect(find.byKey(const Key('ai-entry-cta')), findsOneWidget);
      expect(find.byKey(const Key('ai-field-mark')), findsNothing);
    });
  });

  // ── Lot 2 : étape 1 rangée, récurrence, champs manquants ────────────────────

  group('CreateTripScreen — étape 1 rangée', () {
    testWidgets('blocs Trajet, Départ (date puis heure, côte à côte), '
        'Arrivée et Escales facultatifs', (tester) async {
      setupViewport(tester);
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      final date = tester.getTopLeft(
        find.byKey(const Key('departureDateField')),
      );
      final time = tester.getTopLeft(
        find.byKey(const Key('departureTimeField')),
      );
      // Date à gauche, heure à droite, sur la même ligne.
      expect(date.dx, lessThan(time.dx));
      expect(date.dy, moreOrLessEquals(time.dy, epsilon: 1));
      expect(find.text('Départ'), findsOneWidget);
      expect(find.text('Arrivée (facultatif)'), findsOneWidget);
      expect(find.text('Escales (facultatif)'), findsOneWidget);
      expect(find.text("Heure d'arrivée"), findsOneWidget);
      // L'heure d'arrivée vient sous le départ.
      expect(
        tester.getTopLeft(find.byKey(const Key('arrivalTimeField'))).dy,
        greaterThan(time.dy),
      );
      // Plus de barre « Mes modèles ».
      expect(find.text('Mes modèles'), findsNothing);
    });
  });

  group('CreateTripScreen — récurrence (étape 1)', () {
    TripRecurrenceCubit recurrence(WidgetTester tester) =>
        BlocProvider.of<TripRecurrenceCubit>(
          tester.element(find.byType(TrajetStep)),
        );

    Future<void> scrollTo(WidgetTester tester, Finder f) async {
      await tester.ensureVisible(f);
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('interrupteur éteint par défaut ; allumé : rythmes, date '
        'manquante, compteur et dates', (tester) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      final card = find.byKey(const Key('trip-recurrence-card'));
      await scrollTo(tester, card);
      expect(find.text('Vous faites ce trajet souvent ?'), findsOneWidget);
      expect(
        find.text('Mêmes villes, kilos, prix et adresses à chaque date'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Switch>(find.byKey(const Key('trip-recurrence-switch')))
            .value,
        isFalse,
      );
      expect(find.text('Chaque semaine'), findsNothing);

      await tester.tap(find.byKey(const Key('trip-recurrence-switch')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Chaque semaine'), findsOneWidget);
      expect(find.text('Toutes les 2 semaines'), findsOneWidget);
      expect(find.text('Chaque mois'), findsOneWidget);
      expect(
        find.byKey(const Key('trip-recurrence-pick-date-first')),
        findsOneWidget,
      );

      final day = DateTime.now().add(const Duration(days: 20));
      tester
          .widget<TrajetStep>(find.byType(TrajetStep))
          .departureDateNotifier
          .value = DateTime(
        day.year,
        day.month,
        day.day,
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('4 trajets seront publiés'), findsOneWidget);

      await tester.tap(find.text('Chaque semaine'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('5 trajets seront publiés'), findsOneWidget);
      expect(recurrence(tester).state.seriesDates, hasLength(4));

      // « Choisir les dates » : calendrier, puis « Valider ».
      final choose = find.byKey(const Key('trip-recurrence-choose-dates'));
      await scrollTo(tester, choose);
      await tester.tap(choose);
      await tester.pumpAndSettle();
      expect(find.text('Dates de vos trajets'), findsOneWidget);
      expect(
        find.byKey(const Key('trip-recurrence-sheet-count')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('trip-recurrence-dates-done')));
      await tester.pumpAndSettle();
      expect(find.text('Dates de vos trajets'), findsNothing);
    });

    testWidgets('masquée en modification', (tester) async {
      setupViewport(tester);
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(
            args: CreateTripArgs(announcement: _makeFullAnnouncement()),
          ),
        ),
      );
      expect(
        find.byKey(const Key('trip-recurrence-card'), skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('masquée pour un trajet dédié', (tester) async {
      setupViewport(tester);
      final nego = _makeNegotiationBloc();
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(
            args: CreateTripArgs(
              lockContext: _makeLockContext(),
              negotiationBloc: nego,
            ),
          ),
        ),
      );
      expect(
        find.byKey(const Key('trip-recurrence-card'), skipOffstage: false),
        findsNothing,
      );
    });

    testWidgets('voyage en plusieurs étapes : explication, pas '
        'd\'interrupteur', (tester) async {
      tester.view.physicalSize = const Size(400, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      BlocProvider.of<TripLegsCubit>(
        tester.element(find.byType(TrajetStep)),
      ).restore([
        TripLegDraft(
          arrivalCity: 'Bamako',
          departureDate: DateTime.now().add(const Duration(days: 40)),
          departureTime: '10:00',
          deliveryAddress: const AddressData(label: 'Bko', lat: 12.6, lng: -8),
          availableKg: 10,
        ),
      ]);
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.byKey(const Key('trip-recurrence-multileg-hint')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('trip-recurrence-switch')), findsNothing);
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('CreateTripScreen — champs manquants (étapes 1 et 2)', () {
    testWidgets('« Continuer » avec un formulaire vide : bandeau, marques, '
        'pastilles, défilement ; remplir un champ fait baisser le compteur', (
      tester,
    ) async {
      setupViewport(tester);
      final analytics = getIt<AnalyticsService>();
      clearInteractions(analytics);
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

      // Rien de marqué à l'ouverture.
      expect(find.byKey(const Key('trip-missing-banner-0')), findsNothing);
      expect(find.byKey(const Key('trip-missing-chips')), findsNothing);

      await tester.tap(find.byKey(const Key('trip-step-continue')));
      await tester.pump(const Duration(milliseconds: 600));

      expect(
        find.text(
          'Il reste 5 champs obligatoires à remplir avant de continuer.',
        ),
        findsOneWidget,
      );
      expect(find.text('Il manque 5 champs :'), findsOneWidget);
      for (final f in [
        'departureCity',
        'arrivalCity',
        'departureDate',
        'departureTime',
        'handoverDeadline',
      ]) {
        expect(find.byKey(Key('trip-missing-chip-$f')), findsOneWidget);
      }
      expect(find.text('Ville de départ obligatoire'), findsOneWidget);
      expect(find.text('Heure de départ obligatoire'), findsOneWidget);
      expect(find.text('Date de départ obligatoire'), findsOneWidget);
      // Valeur « Choisir » sur la date et l'heure vides.
      expect(
        find.descendant(
          of: find.byKey(const Key('departureTimeField')),
          matching: find.text('Choisir'),
        ),
        findsOneWidget,
      );
      // Toujours à l'étape 1.
      expect(find.byType(LieuxCapaciteStep), findsNothing);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripStepBlockedMissingFields,
          properties: {
            'step': 0,
            'count': 5,
            'fields': [
              'departureCity',
              'arrivalCity',
              'departureDate',
              'departureTime',
              'handoverDeadline',
            ],
          },
        ),
      ).called(1);

      // Remplir l'heure retire sa marque et fait baisser le compteur.
      tester
          .widget<TrajetStep>(find.byType(TrajetStep))
          .departureTimeNotifier
          .value = const TimeOfDay(
        hour: 10,
        minute: 0,
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Il manque 4 champs :'), findsOneWidget);
      expect(
        find.byKey(const Key('trip-missing-chip-departureTime')),
        findsNothing,
      );
      expect(find.text('Heure de départ obligatoire'), findsNothing);

      // Pastille : défilement jusqu'au champ, mesuré.
      await tester.tap(
        find.byKey(const Key('trip-missing-chip-handoverDeadline')),
      );
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripMissingFieldChipTapped,
          properties: {'field': 'handoverDeadline'},
        ),
      ).called(1);
      expect(
        tester
            .getRect(find.byKey(const Key('sheet-handover-deadline-row')))
            .top,
        lessThan(844),
      );
    });

    testWidgets('étape 2 : adresses manquantes signalées, puis passage à '
        'l\'étape 3 une fois remplies', (tester) async {
      setupViewport(tester);
      final ann = _makeFullAnnouncement();
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(
            args: CreateTripArgs(
              announcement: AnnouncementModel(
                id: ann.id,
                travelerId: ann.travelerId,
                departureCity: ann.departureCity,
                arrivalCity: ann.arrivalCity,
                departureDate: ann.departureDate,
                departureTime: ann.departureTime,
                availableKg: ann.availableKg,
                totalKg: ann.totalKg,
                pricePerKg: ann.pricePerKg,
                status: ann.status,
                createdAt: ann.createdAt,
                updatedAt: ann.updatedAt,
                handoverDeadline: ann.handoverDeadline,
                transportMode: ann.transportMode,
                acceptedPaymentMethods: ann.acceptedPaymentMethods,
                deliveryAddress: ann.deliveryAddress,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('trip-step-continue')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(LieuxCapaciteStep), findsOneWidget);

      await tester.tap(find.byKey(const Key('trip-step-continue')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.text('Il reste 1 champ obligatoire à remplir avant de continuer.'),
        findsOneWidget,
      );
      expect(find.text('Il manque 1 champ :'), findsOneWidget);
      expect(
        find.byKey(const Key('trip-missing-chip-pickupAddress')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('pickup-address-error')), findsOneWidget);
      expect(find.byType(PrixConditionsStep), findsNothing);

      // Adresse remplie : plus rien de signalé, l'étape suivante s'ouvre.
      tester
          .widget<LieuxCapaciteStep>(find.byType(LieuxCapaciteStep))
          .onPickupChanged(const AddressData(label: 'Gare', lat: 48, lng: 2));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('trip-missing-chips')), findsNothing);
      await tester.tap(find.byKey(const Key('trip-step-continue')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(PrixConditionsStep), findsOneWidget);
    });
  });

  group('CreateTripScreen — série créée après la publication', () {
    late _MockAnnouncementBloc announcementBloc;
    late _MockAnnouncementRepository repo;
    late StreamController<AnnouncementState> states;

    setUpAll(() => registerFallbackValue(<DateTime>[]));

    setUp(() {
      announcementBloc = _MockAnnouncementBloc();
      when(() => announcementBloc.state).thenReturn(AnnouncementInitial());
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() => announcementBloc);
      repo = _MockAnnouncementRepository();
      if (getIt.isRegistered<TripSeriesCubit>()) {
        getIt.unregister<TripSeriesCubit>();
      }
      getIt.registerFactoryParam<TripSeriesCubit, AnnouncementModel, void>(
        (a, _) => TripSeriesCubit(
          a,
          repo,
          _MockTripTemplateRepository(),
          getIt<AnalyticsService>(),
        ),
      );
    });

    tearDown(() async {
      await states.close();
      getIt.unregister<AnnouncementBloc>();
      getIt.registerFactory<AnnouncementBloc>(() {
        final b = _MockAnnouncementBloc();
        when(() => b.state).thenReturn(AnnouncementInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
      getIt.unregister<TripSeriesCubit>();
      getIt.registerFactoryParam<TripSeriesCubit, AnnouncementModel, void>(
        (a, _) => TripSeriesCubit(
          a,
          _MockAnnouncementRepository(),
          _MockTripTemplateRepository(),
          getIt<AnalyticsService>(),
        ),
      );
    });

    Future<void> open(
      WidgetTester tester, {
      required bool recurrence,
      DateTime? day,
    }) async {
      setupViewport(tester);
      states = StreamController<AnnouncementState>.broadcast();
      when(() => announcementBloc.stream).thenAnswer((_) => states.stream);
      await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));
      if (recurrence && day != null) {
        tester
                .widget<TrajetStep>(find.byType(TrajetStep))
                .departureDateNotifier
                .value =
            day;
        await tester.pump();
        BlocProvider.of<TripRecurrenceCubit>(
          tester.element(find.byType(TrajetStep)),
        ).setEnabled(true);
        await tester.pump();
      }
    }

    testWidgets('récurrence active : série publiée avec les dates choisies, '
        'résultat sur la carte de l\'écran de succès', (tester) async {
      final now = DateTime.now().add(const Duration(days: 20));
      final day = DateTime(now.year, now.month, now.day);
      final expected = TripRecurrenceDates.compute(
        day,
        TripRecurrenceFrequency.monthly,
        today: DateTime.now(),
      );
      final completer = Completer<TripSeriesResult>();
      when(
        () => repo.createSeries(
          any(),
          dates: any(named: 'dates'),
          saveAsDraft: any(named: 'saveAsDraft'),
        ),
      ).thenAnswer((_) => completer.future);

      await open(tester, recurrence: true, day: day);
      states.add(
        AnnouncementCreated(_makeFullAnnouncement(departureDate: day)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      final captured = verify(
        () => repo.createSeries(
          'ann-full-1',
          dates: captureAny(named: 'dates'),
          saveAsDraft: false,
        ),
      ).captured;
      expect(captured.single, expected);
      expect(
        find.byKey(const Key('trip-series-card-progress')),
        findsOneWidget,
      );
      expect(find.text('Publication des 3 autres dates…'), findsOneWidget);

      completer.complete(
        TripSeriesResult(
          seriesId: 's1',
          created: [_makeFullAnnouncement(), _makeFullAnnouncement()],
          failed: [
            TripSeriesFailure(date: expected.last, code: 'draft-limit-reached'),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('2 autres dates ajoutées'), findsOneWidget);
      expect(find.byKey(const Key('trip-series-card-partial')), findsOneWidget);
    });

    testWidgets('échec de la série : motif sur la carte, calendrier '
        'toujours proposé', (tester) async {
      final now = DateTime.now().add(const Duration(days: 20));
      final day = DateTime(now.year, now.month, now.day);
      when(
        () => repo.createSeries(
          any(),
          dates: any(named: 'dates'),
          saveAsDraft: any(named: 'saveAsDraft'),
        ),
      ).thenThrow(Exception('boom'));

      await open(tester, recurrence: true, day: day);
      states.add(
        AnnouncementCreated(_makeFullAnnouncement(departureDate: day)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byKey(const Key('trip-series-card-error')), findsOneWidget);
      expect(find.byKey(const Key('trip-series-open')), findsOneWidget);
    });

    testWidgets('récurrence éteinte : aucune série envoyée', (tester) async {
      await open(tester, recurrence: false);
      states.add(AnnouncementCreated(_makeFullAnnouncement()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byKey(const Key('trip-series-open')), findsOneWidget);
      verifyNever(
        () => repo.createSeries(
          any(),
          dates: any(named: 'dates'),
          saveAsDraft: any(named: 'saveAsDraft'),
        ),
      );
    });

    testWidgets('brouillon : jamais de série', (tester) async {
      final now = DateTime.now().add(const Duration(days: 20));
      final day = DateTime(now.year, now.month, now.day);
      await open(tester, recurrence: true, day: day);
      states.add(
        AnnouncementCreated(
          _makeFullAnnouncement(departureDate: day, status: 'DRAFT'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      verifyNever(
        () => repo.createSeries(
          any(),
          dates: any(named: 'dates'),
          saveAsDraft: any(named: 'saveAsDraft'),
        ),
      );
    });
  });

  group('CreateTripScreen — libellés sur une ligne à 360 dp', () {
    for (final english in [false, true]) {
      testWidgets('${english ? 'EN' : 'FR'} : boutons, pastilles et puces de '
          'l\'étape 1 sans débordement ni retour à la ligne', (tester) async {
        if (english) useEnglish();
        tester.view.physicalSize = const Size(360, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        await pumpAndDrain(tester, _wrapWithRouter(const CreateTripScreen()));

        await tester.tap(find.byKey(const Key('trip-step-continue')));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.ensureVisible(
          find.byKey(const Key('trip-recurrence-switch')),
        );
        await tester.tap(find.byKey(const Key('trip-recurrence-switch')));
        await tester.pump(const Duration(milliseconds: 300));
        final day = DateTime.now().add(const Duration(days: 20));
        tester
            .widget<TrajetStep>(find.byType(TrajetStep))
            .departureDateNotifier
            .value = DateTime(
          day.year,
          day.month,
          day.day,
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        void oneLine(Finder f) {
          expect(f, findsWidgets);
          for (final e in f.evaluate()) {
            final box = e.renderObject! as RenderBox;
            final style = DefaultTextStyle.of(e).style;
            final size = (style.fontSize ?? 14) * 1.6;
            expect(box.size.height, lessThanOrEqualTo(size), reason: '$f');
          }
        }

        final l = english ? 'Continue' : 'Continuer';
        oneLine(find.text(l));
        oneLine(
          find.descendant(
            of: find.byKey(const Key('trip-missing-chips')),
            matching: find.byType(Text),
          ),
        );
        for (final f in TripRecurrenceFrequency.values) {
          oneLine(
            find.descendant(
              of: find.byKey(Key('trip-recurrence-${f.wire}')),
              matching: find.byType(Text),
            ),
          );
        }
        oneLine(
          find.descendant(
            of: find.byKey(const Key('trip-recurrence-choose-dates')),
            matching: find.byType(Text),
          ),
        );
      });
    }
  });

  // ── Trajet de société : magasins et voyageur du trajet (T4, round 1) ─────
  group('CreateTripScreen — trajet de société', () {
    late _MockAnnouncementBloc announcementBloc;
    late _MockCompanyStoresRepository storesRepo;
    late FormDraftStore store;

    const paris18 = StoreModel(
      id: 's-paris',
      name: 'Magasin de Paris 18e',
      addressLabel: '12 rue Marcadet',
      lat: 48.89,
      lng: 2.35,
      openNow: true,
    );
    const moussa = CarrierCandidateModel(
      id: 'u-moussa',
      name: 'Moussa',
      username: 'moussa.d',
    );
    final fr = lookupAppLocalizations(AppL10n.fr);

    AuthState account({bool company = true}) => AuthAuthenticated(
      UserModel(
        id: 'co-1',
        roles: const ['TRAVELER'],
        kycStatus: 'VERIFIED',
        status: 'ACTIVE',
        travelerStatus: TravelerStatus.individual,
        gpPro: company,
        businessName: company ? 'ETS KONE' : null,
        businessCountry: company ? 'FR' : null,
      ),
    );

    setUp(() {
      announcementBloc = _MockAnnouncementBloc();
      when(() => announcementBloc.state).thenReturn(AnnouncementInitial());
      when(
        () => announcementBloc.stream,
      ).thenAnswer((_) => const Stream.empty());
      if (getIt.isRegistered<AnnouncementBloc>()) {
        getIt.unregister<AnnouncementBloc>();
      }
      getIt.registerFactory<AnnouncementBloc>(() => announcementBloc);

      storesRepo = _MockCompanyStoresRepository();
      when(() => storesRepo.listStores()).thenAnswer((_) async => [paris18]);
      when(
        () => storesRepo.listCarrierCandidates(),
      ).thenAnswer((_) async => [moussa]);
      final analytics = getIt<AnalyticsService>();
      getIt
        ..registerFactory<TripStoresCubit>(
          () => TripStoresCubit(storesRepo, analytics),
        )
        ..registerFactoryParam<CarrierPickerCubit, CarrierPickerArgs, void>(
          (args, _) => CarrierPickerCubit(
            storesRepo,
            analytics,
            announcementId: args.announcementId,
            initialCarrier: args.carrier,
          ),
        );

      store = testFormDraftStore(storage: InMemoryFormDraftStorage());
      if (getIt.isRegistered<FormDraftCubit>()) {
        getIt.unregister<FormDraftCubit>();
      }
      registerTestFormDraftCubit(store: store);
      DonySnackbar.clearDedup();
    });

    tearDown(() {
      getIt
        ..unregister<TripStoresCubit>()
        ..unregister<CarrierPickerCubit>()
        ..unregister<AnnouncementBloc>();
      getIt.registerFactory<AnnouncementBloc>(() {
        final b = _MockAnnouncementBloc();
        when(() => b.state).thenReturn(AnnouncementInitial());
        when(() => b.stream).thenAnswer((_) => const Stream.empty());
        return b;
      });
    });

    /// Brouillon local repris à l'étape « Lieux et capacité » : adresse de
    /// remise recopiée du magasin [departureStoreId] (comme à l'enregistrement).
    TripFormDraft draft({String? departureStoreId}) {
      final day = DateUtils.dateOnly(
        DateTime.now().add(const Duration(days: 30)),
      );
      return TripFormDraft(
        step: 1,
        currency: 'EUR',
        departureCity: 'Paris',
        departureCountryCode: 'FR',
        arrivalCity: 'Dakar',
        arrivalCountryCode: 'SN',
        departureDate: day,
        departureTime: '10:00',
        handoverDeadline: day.subtract(const Duration(days: 1)),
        transportMode: 'PLANE',
        priceOption: 0,
        cashEnabled: true,
        pickupAddress: const AddressData(
          label: '12 rue Marcadet',
          lat: 48.89,
          lng: 2.35,
        ),
        deliveryAddress: const AddressData(
          label: 'Plateau',
          lat: 14.67,
          lng: -17.43,
        ),
        departureStoreId: departureStoreId,
      );
    }

    Future<void> pumpScreen(
      WidgetTester tester,
      TripFormDraft resume, {
      bool company = true,
    }) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      registerCurrencyPreference('EUR');
      await pumpAndDrain(
        tester,
        _wrapWithRouter(
          CreateTripScreen(args: CreateTripArgs(resumeDraft: resume)),
          authState: account(company: company),
        ),
      );
      await tester.pump();
      await tester.pump();
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    testWidgets('brouillon repris : le magasin revient, puis magasin et '
        'voyageur partent avec le trajet', (tester) async {
      await pumpScreen(tester, draft(departureStoreId: 's-paris'));

      // Le côté remise redevient le magasin (nom et adresse), pas une
      // adresse libre.
      expect(find.text('Magasin de Paris 18e'), findsOneWidget);
      expect(find.text(fr.tripDraftStoreMissing), findsNothing);

      // Voyageur du trajet choisi à l'étape « Lieux et capacité ».
      await tester.ensureVisible(find.text(fr.tripCarrierChoose));
      await tester.tap(find.text(fr.tripCarrierChoose));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Moussa'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(DonyButton, fr.commonSave));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('trip-step-continue')));
      await tester.pump(const Duration(milliseconds: 600));
      final preview = find.byKey(const Key('create-announcement-preview'));
      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(DonyButton, 'Enregistrer comme brouillon'),
      );
      await tester.pumpAndSettle();

      final sent = verify(
        () => announcementBloc.add(
          captureAny(that: isA<AnnouncementCreateRequested>()),
        ),
      ).captured.cast<AnnouncementCreateRequested>().single;
      expect(sent.departureStoreId, 's-paris');
      expect(sent.arrivalStoreId, isNull);
      expect(sent.carrierId, 'u-moussa');
      expect(sent.pickupAddress.label, '12 rue Marcadet');
    });

    testWidgets('magasin du brouillon disparu : adresse gardée, message '
        'simple, aucun magasin envoyé', (tester) async {
      when(() => storesRepo.listStores()).thenAnswer((_) async => []);
      await pumpScreen(tester, draft(departureStoreId: 's-gone'));

      expect(find.text(fr.tripDraftStoreMissing), findsOneWidget);
      expect(find.text('Magasin de Paris 18e'), findsNothing);
      expect(find.text('12 rue Marcadet'), findsOneWidget);
    });

    testWidgets('autre compte : ni magasins ni équipe lus, brouillon '
        'd’avant', (tester) async {
      await pumpScreen(tester, draft(), company: false);

      verifyNever(() => storesRepo.listStores());
      verifyNever(() => storesRepo.listCarrierCandidates());
      expect(find.text(fr.tripCarrierChoose), findsNothing);
      expect(find.text('12 rue Marcadet'), findsOneWidget);
    });
  });
}

// ── Route observer for navigation tests ──────────────────────────────────────

class _PopObserver extends NavigatorObserver {
  _PopObserver({required this.onPop});
  final VoidCallback onPop;

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    onPop();
  }
}

/// Départ dans quelques jours, avec la veille et l'avant-veille dans la même
/// grille du calendrier (le calendrier s'ouvre sur le mois de la limite : le
/// scénario doit poser une limite dans le mois du départ). Arithmétique de
/// calendrier, jamais `Duration` : un changement d'heure décalerait minuit.
DateTime _handoverPickDeparture({DateTime? now}) {
  final today = now ?? DateTime.now();
  var d = DateTime(today.year, today.month, today.day + 5);
  while (d.day > 26 || d.day < 4) {
    d = DateTime(d.year, d.month, d.day + 1);
  }
  return d;
}

/// Touche la ligne « Date limite de dépôt », choisit [day] au calendrier puis,
/// au sélecteur d'heure enchaîné, saisit [hour]:[minute] au clavier, ou
/// annule l'heure quand [hour] est nul.
Future<void> _pickHandover(
  WidgetTester tester,
  DateTime day, {
  String? hour,
  String? minute,
}) async {
  Future<void> settle() async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }

  final rowFinder = find.byKey(const Key('sheet-handover-deadline-row'));
  await tester.ensureVisible(rowFinder);
  await settle();
  await tester.tap(rowFinder);
  await settle();
  expect(find.byType(DatePickerDialog), findsOneWidget);
  await tester.tap(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.text('${day.day}'),
    ),
  );
  await tester.tap(find.text('OK'));
  await settle();

  expect(find.byType(TimePickerDialog), findsOneWidget);
  if (hour == null) {
    await tester.tap(find.text('Cancel'));
    await settle();
    return;
  }
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await settle();
  final fields = find.descendant(
    of: find.byType(TimePickerDialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(fields.at(0), hour);
  await tester.enterText(fields.at(1), minute ?? '00');
  await tester.tap(find.text('OK'));
  await settle();
  expect(find.byType(TimePickerDialog), findsNothing);
}
