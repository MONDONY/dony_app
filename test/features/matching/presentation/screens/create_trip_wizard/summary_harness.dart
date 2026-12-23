import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_event.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/summary_step.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/trip_wizard_publisher.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_bloc.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_event.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_state.dart';
import 'package:dony/features/shopping/bloc/shopping_option_draft_cubit.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../helpers/stripe_account_test_doubles.dart';

class MockAnalytics extends Mock implements AnalyticsService {}

class MockAnnouncementBloc
    extends MockBloc<AnnouncementEvent, AnnouncementState>
    implements AnnouncementBloc {}

class MockMobileMoneyAccountBloc
    extends MockBloc<MobileMoneyAccountEvent, MobileMoneyAccountState>
    implements MobileMoneyAccountBloc {}

class MockStoresRepository extends Mock implements CompanyStoresRepository {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

class FakeAnnouncementEvent extends Fake implements AnnouncementEvent {}

const kPickup = AddressData(label: 'Gare de Lyon', lat: 48.84, lng: 2.37);
const kDelivery = AddressData(label: 'Almadies', lat: 14.74, lng: -17.51);

TripWizardData completeWizardData() => TripWizardData(
  departureCity: 'Paris',
  departureCountryCode: 'FR',
  arrivalCity: 'Dakar',
  arrivalCountryCode: 'SN',
  departureDate: DateTime(2026, 12, 19),
  departureTime: const TimeOfDay(hour: 10, minute: 0),
  handoverDeadline: DateTime(2026, 12, 18, 20),
  pickup: kPickup,
  delivery: kDelivery,
  pricePerKg: 8,
  currency: 'EUR',
);

/// Écran 6 monté sous un routeur, avec les blocs du parcours (doublures).
class SummaryHarness {
  SummaryHarness() {
    analytics = MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  }

  late final MockAnalytics analytics;
  late TripWizardCubit wizard;
  late MockAnnouncementBloc announcements;
  // ignore: close_sinks, fermé par le tearDown de [pump].
  final StreamController<AnnouncementState> annStates =
      StreamController<AnnouncementState>.broadcast();
  late TripLegsCubit legs;
  late TripStoresCubit stores;
  late TripRecurrenceCubit recurrence;
  late GoRouter router;
  StripeAccountBloc? stripe;
  MobileMoneyAccountBloc? mobileMoney;

  static void registerFallbacks() {
    registerFallbackValue(FakeAnnouncementEvent());
  }

  /// Monte l'écran. [stripeState] `null` : aucun bloc Stripe fourni.
  Future<void> pump(
    WidgetTester tester, {
    TripWizardData? data,
    StripeAccountState? stripeState,
    MobileMoneyAccountState? mobileMoneyState,
    Locale locale = AppL10n.fr,
    double width = 360,
    AuthState? authState,
    TripWizardPublisher? publisher,
    TripWizardGridCubit? grid,
    bool dark = false,
    double height = 2400,
    ShoppingOptionDraftCubit? shoppingOption,
  }) async {
    tester.view.physicalSize = Size(width * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    wizard = TripWizardCubit(
      analytics,
      isCompany: false,
      isGpPro: false,
      now: () => DateTime(2026, 12, 11, 10),
    )..restore(data ?? completeWizardData(), TripWizardStep.summary);
    addTearDown(wizard.close);
    addTearDown(annStates.close);

    announcements = MockAnnouncementBloc();
    whenListen(
      announcements,
      annStates.stream,
      initialState: AnnouncementInitial(),
    );
    legs = TripLegsCubit(analytics);
    addTearDown(legs.close);
    stores = TripStoresCubit(MockStoresRepository(), analytics);
    addTearDown(stores.close);
    recurrence = TripRecurrenceCubit(analytics);
    addTearDown(recurrence.close);
    stripe = stripeState == null
        ? null
        : stubStripeAccountBloc(state: stripeState);
    if (mobileMoneyState != null) {
      final mm = MockMobileMoneyAccountBloc();
      when(() => mm.state).thenReturn(mobileMoneyState);
      when(() => mm.stream).thenAnswer((_) => const Stream.empty());
      mobileMoney = mm;
    } else {
      mobileMoney = null;
    }

    MockAuthBloc? auth;
    if (authState != null) {
      auth = MockAuthBloc();
      when(() => auth!.state).thenReturn(authState);
      when(() => auth!.stream).thenAnswer((_) => const Stream.empty());
      when(() => auth!.isClosed).thenReturn(false);
    }

    Widget wizardPage() => MultiBlocProvider(
      providers: [
        BlocProvider<TripWizardCubit>.value(value: wizard),
        BlocProvider<AnnouncementBloc>.value(value: announcements),
        BlocProvider<TripLegsCubit>.value(value: legs),
        BlocProvider<TripStoresCubit>.value(value: stores),
        BlocProvider<TripRecurrenceCubit>.value(value: recurrence),
        if (stripe case final s?)
          BlocProvider<StripeAccountBloc>.value(value: s),
        if (mobileMoney case final m?)
          BlocProvider<MobileMoneyAccountBloc>.value(value: m),
        if (auth case final a?) BlocProvider<AuthBloc>.value(value: a),
        if (grid case final g?)
          BlocProvider<TripWizardGridCubit>.value(value: g),
        if (shoppingOption case final o?)
          BlocProvider<ShoppingOptionDraftCubit>.value(value: o),
      ],
      child: TripWizardPublishScope(
        publisher: publisher,
        child: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: SummaryStep(),
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(padding: EdgeInsets.all(20), child: SummaryNavBar()),
          ),
        ),
      ),
    );

    router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
          routes: [GoRoute(path: 'wizard', builder: (_, _) => wizardPage())],
        ),
        GoRoute(
          path: '/connect/onboarding/intro',
          builder: (_, _) => const Scaffold(body: Text('onboarding-intro')),
        ),
        GoRoute(
          path: '/payments/mobile-money/account',
          builder: (_, _) => const Scaffold(body: Text('mm-account')),
        ),
        // Écran de la limite mensuelle : « Publier » rend `true`.
        GoRoute(
          path: '/trips/publish-blocked',
          builder: (context, _) => Scaffold(
            body: TextButton(
              key: const Key('blocked-done'),
              onPressed: () => context.pop(true),
              child: const Text('blocked'),
            ),
          ),
        ),
        GoRoute(
          path: '/profile/upgrade-to-pro',
          builder: (_, _) => const Scaffold(body: Text('upgrade')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    unawaited(router.push('/wizard'));
    await settle(tester);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  /// Touche le widget de clé [key]. « Publier mon trajet »
  /// (`summary-publish`) et « Enregistrer en brouillon »
  /// (`summary-save-draft`) sont dans la feuille de confirmation : quand elle
  /// est fermée, « Publier le trajet » de la barre du bas l'ouvre d'abord.
  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(Key(key));
    if (finder.evaluate().isEmpty &&
        (key == 'summary-publish' || key == 'summary-save-draft')) {
      await openConfirmSheet(tester);
    }
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  /// « Publier le trajet » : ouvre la feuille de confirmation.
  Future<void> openConfirmSheet(WidgetTester tester) async {
    final open = find.byKey(const Key('summary-publish-open'));
    await tester.ensureVisible(open);
    await tester.pump();
    await tester.tap(open);
    await settle(tester);
  }

  /// Événements envoyés à l'`AnnouncementBloc`.
  List<AnnouncementEvent> sentEvents() => verify(
    () => announcements.add(captureAny()),
  ).captured.cast<AnnouncementEvent>();
}
