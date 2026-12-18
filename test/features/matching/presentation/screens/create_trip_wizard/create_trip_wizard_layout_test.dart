import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/models/connect_account_status.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/features/auth/bloc/auth_bloc.dart';
import 'package:dony/features/auth/bloc/auth_state.dart';
import 'package:dony/features/auth/data/models/user_model.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/bloc/city_search_event.dart';
import 'package:dony/features/city/bloc/city_search_state.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/matching/bloc/announcement_bloc.dart';
import 'package:dony/features/matching/bloc/announcement_event.dart';
import 'package:dony/features/matching/bloc/announcement_state.dart';
import 'package:dony/features/matching/bloc/trip_legs_cubit.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_recurrence_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_suggestions_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_company_trips_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_content_catalog_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/models/trip_carrier.dart';
import 'package:dony/features/matching/data/models/trip_price_suggestion.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/data/repositories/price_suggestion_repository.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/create_trip_wizard_screen.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_bloc.dart';
import 'package:dony/features/payments/bloc/mobile_money_account_state.dart';
import 'package:dony/features/pickup_addresses/data/repositories/pickup_address_repository.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:dony/features/stripe_account/bloc/stripe_account_bloc.dart';
import 'package:dony/features/traveler_status/data/traveler_status.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../features/matching/presentation/widgets/trip_owner/trip_card_harness.dart'
    show loadAppFonts;
import '../../../../../helpers/mock_recent_city_store.dart';
import '../../../../../helpers/stripe_account_test_doubles.dart';
import 'summary_harness.dart'
    show
        MockAnalytics,
        MockAnnouncementBloc,
        MockAuthBloc,
        MockMobileMoneyAccountBloc,
        MockStoresRepository,
        SummaryHarness,
        kDelivery,
        kPickup;

class _MockCitySearchBloc extends MockBloc<CitySearchEvent, CitySearchState>
    implements CitySearchBloc {}

class _MockAddressService extends Mock implements AddressAutocompleteService {}

class _MockPickups extends Mock implements PickupAddressRepository {}

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

class _MockPriceSuggestions extends Mock implements PriceSuggestionRepository {}

class _MockPriceGrid extends Mock implements PriceGridRepository {}

class _MockContentCategories extends Mock
    implements IContentCategoryRepository {}

const _particulier = UserModel(
  id: 'u1',
  roles: ['TRAVELER'],
  kycStatus: 'VERIFIED',
  status: 'ACTIVE',
  travelerStatus: TravelerStatus.individual,
);

const _societe = UserModel(
  id: 'u2',
  roles: ['TRAVELER'],
  kycStatus: 'VERIFIED',
  status: 'ACTIVE',
  gpPro: true,
  businessName: 'Sahel Express',
  businessCountry: 'FR',
);

const _parisStore = StoreModel(
  id: 'm1',
  name: 'Boutique Paris 18',
  addressLabel: '1 rue Ordener, Paris',
  city: 'Paris',
  lat: 48.89,
  lng: 2.35,
);

const _dakarStore = StoreModel(
  id: 'm2',
  name: 'Boutique Dakar Plateau',
  addressLabel: '2 avenue Pompidou, Dakar',
  city: 'Dakar',
  lat: 14.69,
  lng: -17.44,
);

const _team = [
  CarrierCandidateModel(id: 'a', name: 'Awa Diop', username: 'awa'),
  CarrierCandidateModel(id: 'b', name: 'Bakary Traoré', username: 'bakary'),
  CarrierCandidateModel(id: 'c', name: 'Cheick Sylla', username: 'cheick'),
  CarrierCandidateModel(id: 'd', name: 'Daouda Keita', username: 'daouda'),
  CarrierCandidateModel(id: 'e', name: 'Eloi Mensah', username: 'eloi'),
];

/// Départ en 2030 : l'horloge du parcours est figée au 11/12/2026.
final _date = DateTime(2030, 6, 19);

TripWizardData _complete({bool company = false}) => TripWizardData(
  departureCity: 'Paris',
  departureCountryCode: 'FR',
  arrivalCity: 'Dakar',
  arrivalCountryCode: 'SN',
  departureDate: _date,
  departureTime: const TimeOfDay(hour: 10, minute: 0),
  pickup: company ? StoreAddressData(_parisStore) : kPickup,
  delivery: company ? StoreAddressData(_dakarStore) : kDelivery,
  pricePerKg: 8,
  priceTouched: true,
  currency: 'EUR',
  accepted: const ['Livres'],
);

/// Libellés (une ligne, taille du thème) de tous les boutons visibles.
void _expectButtonsOneLine(WidgetTester tester, String reason) {
  for (final button in tester.widgetList<DonyButton>(find.byType(DonyButton))) {
    final finder = find.byWidget(button);
    expect(
      tester.getSize(finder).height,
      54,
      reason: '$reason : ${button.label}',
    );
    if (button.isLoading) continue;
    // Le libellé ne rapetisse pas : le `FittedBox` du bouton plein largeur
    // rendrait sinon une police plus petite que celle des autres boutons.
    final fitted = find.descendant(
      of: finder,
      matching: find.byType(FittedBox),
    );
    if (fitted.evaluate().isEmpty) continue;
    final text = find.descendant(of: fitted, matching: find.byType(Text));
    expect(
      tester.getSize(text).width,
      lessThanOrEqualTo(tester.getSize(fitted).width + 0.5),
      reason: '$reason : « ${button.label} » est réduit pour rentrer',
    );
    expect(
      _lineCount(tester, text, button.label.length),
      1,
      reason: '$reason : « ${button.label} » sur plusieurs lignes',
    );
  }
  for (final button in find.byType(TextButton).evaluate()) {
    final texts = find.descendant(
      of: find.byWidget(button.widget),
      matching: find.byType(Text),
    );
    for (final text in texts.evaluate()) {
      final paragraph = find.byWidget(text.widget);
      final data = (text.widget as Text).data;
      if (data == null || data.isEmpty) continue;
      final lines = _lineCount(tester, paragraph, data.length);
      expect(
        lines,
        1,
        reason: '$reason : lien « ${(text.widget as Text).data} » coupé',
      );
    }
  }
}

int _lineCount(WidgetTester tester, Finder text, int length) => tester
    .renderObject<RenderParagraph>(text)
    .getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: length))
    .map((b) => b.top.round())
    .toSet()
    .length;

/// Textes affichés : jamais de tiret cadratin, jamais « Dony » (la marque est
/// Yadony), jamais de majuscules d'affichage.
void _expectTextRules(WidgetTester tester, String reason) {
  for (final text in tester.widgetList<Text>(find.byType(Text))) {
    final value = text.data ?? text.textSpan?.toPlainText() ?? '';
    expect(value.contains('—'), isFalse, reason: '$reason : « $value »');
    expect(
      RegExp(r'\bDony\b').hasMatch(value),
      isFalse,
      reason: '$reason : « $value »',
    );
  }
}

void main() {
  late MockAnalytics analytics;
  late MockStoresRepository storesRepository;
  late _MockAnnouncements announcements;
  late MockAnnouncementBloc announcementBloc;
  late StreamController<AnnouncementState> announcementStates;
  final cleanups = <void Function()>[];

  void register<T extends Object>(T Function() factory) {
    if (getIt.isRegistered<T>()) getIt.unregister<T>();
    getIt.registerFactory<T>(factory);
    cleanups.add(() {
      if (getIt.isRegistered<T>()) getIt.unregister<T>();
    });
  }

  void registerSingle<T extends Object>(T instance) {
    if (getIt.isRegistered<T>()) getIt.unregister<T>();
    getIt.registerSingleton<T>(instance);
    cleanups.add(() {
      if (getIt.isRegistered<T>()) getIt.unregister<T>();
    });
  }

  setUpAll(() async {
    registerCityFallbackValues();
    SummaryHarness.registerFallbacks();
    await loadAppFonts();
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  setUp(() {
    analytics = MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    registerFakeRecentCityStore();
    storesRepository = MockStoresRepository();
    announcements = _MockAnnouncements();
    when(() => storesRepository.listStores()).thenAnswer((_) async => const []);
    when(
      () => storesRepository.listCarrierCandidates(),
    ).thenAnswer((_) async => _team);
    when(() => announcements.getMyAnnouncements()).thenAnswer(
      (_) async => (announcements: <AnnouncementModel>[], totalElements: 0),
    );
    final pickups = _MockPickups();
    when(() => pickups.getAll()).thenAnswer((_) async => const []);
    final suggestions = _MockPriceSuggestions();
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
    final grid = _MockPriceGrid();
    when(() => grid.getItems()).thenAnswer(
      (_) async => const [
        PriceGridItemModel(
          id: 'g1',
          label: 'Téléphone',
          unitPriceNet: 15,
          unitPriceDisplay: 15,
          position: 0,
        ),
        PriceGridItemModel(
          id: 'g2',
          label: 'Ordinateur portable',
          unitPriceNet: 40,
          unitPriceDisplay: 40,
          position: 1,
        ),
      ],
    );
    final categories = _MockContentCategories();
    when(
      () => categories.getCategories(),
    ).thenAnswer((_) async => fallbackCatalog);

    announcementStates = StreamController<AnnouncementState>.broadcast();
    announcementBloc = MockAnnouncementBloc();
    whenListen(
      announcementBloc,
      announcementStates.stream,
      initialState: AnnouncementInitial(),
    );

    register<CitySearchBloc>(() {
      final b = _MockCitySearchBloc();
      whenListen(
        b,
        const Stream<CitySearchState>.empty(),
        initialState: const CitySearchInitial(),
      );
      return b;
    });
    registerSingle<AddressAutocompleteService>(_MockAddressService());
    registerSingle<AnnouncementRepository>(announcements);
    register<TripRecurrenceCubit>(() => TripRecurrenceCubit(analytics));
    if (getIt.isRegistered<TripWizardCubit>()) {
      getIt.unregister<TripWizardCubit>();
    }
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
    cleanups.add(() {
      if (getIt.isRegistered<TripWizardCubit>()) {
        getIt.unregister<TripWizardCubit>();
      }
    });
    register<TripAddressSuggestionsCubit>(
      () => TripAddressSuggestionsCubit(pickups, announcements, analytics),
    );
    register<TripStoresCubit>(
      () => TripStoresCubit(storesRepository, analytics),
    );
    register<TripPriceSuggestionCubit>(
      () => TripPriceSuggestionCubit(suggestions, analytics),
    );
    register<TripWizardGridCubit>(() => TripWizardGridCubit(grid));
    register<TripWizardCompanyTripsCubit>(
      () => TripWizardCompanyTripsCubit(announcements),
    );
    register<TripWizardContentCatalogCubit>(
      () => TripWizardContentCatalogCubit(categories),
    );
    register<AnnouncementBloc>(() => announcementBloc);
    register<MobileMoneyAccountBloc>(() {
      final mm = MockMobileMoneyAccountBloc();
      when(() => mm.state).thenReturn(const MobileMoneyAccountInitial());
      when(() => mm.stream).thenAnswer((_) => const Stream.empty());
      return mm;
    });
    register<TripLegsCubit>(() => TripLegsCubit(analytics));
    if (getIt.isRegistered<CarrierPickerCubit>()) {
      getIt.unregister<CarrierPickerCubit>();
    }
    getIt.registerFactoryParam<CarrierPickerCubit, CarrierPickerArgs, void>(
      (args, _) => CarrierPickerCubit(storesRepository, analytics),
    );
    cleanups.add(() {
      if (getIt.isRegistered<CarrierPickerCubit>()) {
        getIt.unregister<CarrierPickerCubit>();
      }
    });
  });

  tearDown(() async {
    await announcementStates.close();
    for (final c in cleanups) {
      c();
    }
    cleanups.clear();
    unregisterFakeRecentCityStore();
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    required UserModel user,
    Locale locale = AppL10n.fr,
    StripeAccountState? stripeState,
  }) async {
    tester.view.physicalSize = const Size(360 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    registerSingle<StripeAccountBloc>(
      stubStripeAccountBloc(
        state:
            stripeState ??
            const StripeAccountReady(
              ConnectAccountStatus(status: 'ONBOARDING_COMPLETE'),
            ),
      ),
    );
    final auth = MockAuthBloc();
    whenListen(
      auth,
      const Stream<AuthState>.empty(),
      initialState: AuthAuthenticated(user),
    );
    final router = GoRouter(
      initialLocation: '/wizard',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => const Scaffold(body: Text('home-page')),
        ),
        GoRoute(
          path: '/wizard',
          builder: (_, _) => const CreateTripWizardScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider<AuthBloc>.value(
        value: auth,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await settle(tester);
  }

  TripWizardCubit cubitOf(WidgetTester tester) =>
      tester.element(find.byType(StepWizardScaffold)).read<TripWizardCubit>();

  group('récapitulatif à 360 × 640', () {
    /// Défilement nécessaire pour voir le bas de la carte de la somme, et
    /// pour voir le bas de la carte des moyens de paiement.
    Future<({double payment, double amount})> overflow(
      WidgetTester tester, {
      required Locale locale,
      required String currency,
      StripeAccountState? stripeState,
    }) async {
      await pumpScreen(
        tester,
        user: _particulier,
        locale: locale,
        stripeState: stripeState,
      );
      tester.view.physicalSize = const Size(360 * 3, 640 * 3);
      await tester.pump();
      cubitOf(tester).restore(
        _complete().copyWith(currency: currency),
        TripWizardStep.summary,
      );
      await settle(tester);
      await settle(tester);
      final viewport = tester.getRect(
        find
            .descendant(
              of: find.byType(StepWizardScaffold),
              matching: find.byType(SingleChildScrollView),
            )
            .first,
      );
      double past(Key key) =>
          (tester.getRect(find.byKey(key)).bottom - viewport.bottom).clamp(
            0,
            double.infinity,
          );
      expect(tester.takeException(), isNull);
      return (
        payment: past(const Key('summary-payment-card')),
        amount: past(const Key('summary-amount-card')),
      );
    }

    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets(
        'payment and amount fit without scrolling in ${locale.languageCode} (EUR)',
        (tester) async {
          final o = await overflow(tester, locale: locale, currency: 'EUR');
          expect(o.payment, 0);
          expect(o.amount, 0);
        },
      );
    }

    // En franc CFA, le mobile money ajoute une ligne : les moyens de paiement
    // tiennent toujours, la somme demande un court défilement (56 px en
    // français, 36 px en anglais, mesurés le 13/12/2026).
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets(
        'with mobile money (XOF) only a short scroll shows the amount in ${locale.languageCode}',
        (tester) async {
          final o = await overflow(tester, locale: locale, currency: 'XOF');
          expect(o.payment, 0);
          expect(o.amount, lessThanOrEqualTo(60));
        },
      );
    }
  });

  group('360 dp, français et anglais', () {
    const locales = [AppL10n.fr, AppL10n.en];

    for (final locale in locales) {
      for (final company in [false, true]) {
        final profile = company ? 'société' : 'particulier';

        testWidgets(
          'every step fits 360 dp in ${locale.languageCode} without exception ($profile)',
          (tester) async {
            if (company) {
              when(
                () => storesRepository.listStores(),
              ).thenAnswer((_) async => [_parisStore, _dakarStore]);
              when(() => announcements.getMyAnnouncements()).thenAnswer(
                (_) async => (
                  announcements: [
                    AnnouncementModel(
                      id: 't1',
                      travelerId: 'co',
                      departureCity: 'Paris',
                      arrivalCity: 'Dakar',
                      departureDate: DateTime(2026, 11),
                      availableKg: 10,
                      totalKg: 10,
                      pricePerKg: 5,
                      status: 'ACTIVE',
                      createdAt: DateTime(2026),
                      updatedAt: DateTime(2026),
                      carrier: const TripCarrierModel(
                        id: 'a',
                        displayName: 'Awa Diop',
                      ),
                    ),
                  ],
                  totalElements: 1,
                ),
              );
            }
            await pumpScreen(
              tester,
              user: company ? _societe : _particulier,
              locale: locale,
            );
            final cubit = cubitOf(tester);

            for (final step in TripWizardStep.values) {
              cubit.restore(_complete(company: company), step);
              await settle(tester);
              await settle(tester);
              final reason = '${locale.languageCode}/$profile/${step.name}';
              expect(tester.takeException(), isNull, reason: reason);
              _expectButtonsOneLine(tester, reason);
              _expectTextRules(tester, reason);
            }
          },
        );

        testWidgets(
          'missing hint and highlighted fields fit 360 dp in ${locale.languageCode} ($profile)',
          (tester) async {
            await pumpScreen(
              tester,
              user: company ? _societe : _particulier,
              locale: locale,
            );
            final cubit = cubitOf(tester);

            // « Suivant » refusé à chaque écran de saisie : bandeau et champs
            // en orange.
            for (final step in [
              TripWizardStep.route,
              TripWizardStep.when,
              TripWizardStep.pickup,
              TripWizardStep.delivery,
            ]) {
              cubit.restore(
                step == TripWizardStep.route
                    ? const TripWizardData()
                    : _complete().copyWith(
                        departureDate: null,
                        departureTime: null,
                        pickup: null,
                        delivery: null,
                      ),
                step,
              );
              await settle(tester);
              final moved = cubit.next(
                cardUsable: true,
                mobileMoneyUsable: false,
              );
              await settle(tester);
              final reason = '${locale.languageCode}/$profile/${step.name}';
              // Le refus a bien eu lieu : l'écran ne change pas, des champs
              // sont en orange et le bandeau l'annonce.
              expect(moved, isFalse, reason: reason);
              expect(cubit.state.step, step, reason: reason);
              expect(cubit.state.highlighted, isNotEmpty, reason: reason);
              expect(
                find.text(
                  AppLocalizations.of(
                    tester.element(find.byType(StepWizardScaffold)),
                  ).bidWizardMissingHint,
                ),
                findsOneWidget,
                reason: reason,
              );
              expect(tester.takeException(), isNull, reason: reason);
              _expectButtonsOneLine(tester, reason);
              _expectTextRules(tester, reason);
            }
          },
        );
      }

      testWidgets(
        'summary with the card to activate and a long currency line fits in ${locale.languageCode}',
        (tester) async {
          await pumpScreen(
            tester,
            user: _particulier,
            locale: locale,
            stripeState: const StripeAccountReady(
              ConnectAccountStatus(status: 'NOT_CREATED'),
            ),
          );
          final cubit = cubitOf(tester);
          cubit.restore(
            _complete().copyWith(
              currency: 'XOF',
              currencyChosen: false,
              mobileMoney: true,
              itemPricesOn: true,
              description: 'Appelez-moi en arrivant',
              refused: const ['Alcool'],
              recurrence: null,
            ),
            TripWizardStep.summary,
          );
          await settle(tester);
          await settle(tester);

          final reason = '${locale.languageCode}/résumé carte à activer';
          expect(tester.takeException(), isNull, reason: reason);
          _expectButtonsOneLine(tester, reason);
          _expectTextRules(tester, reason);
        },
      );

      testWidgets('the carrier sheet fits 360 dp in ${locale.languageCode}', (
        tester,
      ) async {
        await pumpScreen(tester, user: _societe, locale: locale);
        cubitOf(tester).restore(_complete(company: true), TripWizardStep.route);
        await settle(tester);
        await settle(tester);
        await tester.tap(find.byKey(const Key('carrier-chip-team')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('carrier-row-b')));
        await tester.pump();

        final reason = '${locale.languageCode}/feuille du porteur';
        expect(tester.takeException(), isNull, reason: reason);
        expect(find.byKey(const Key('carrier-sheet-choose')), findsOneWidget);
        _expectButtonsOneLine(tester, reason);
        _expectTextRules(tester, reason);
      });
    }
  });

  group('parcours de bout en bout', () {
    Future<void> tapNext(WidgetTester tester) async {
      await tester.tap(find.text('Suivant'));
      await settle(tester);
      await settle(tester);
    }

    testWidgets('full happy path particulier publishes', (tester) async {
      await pumpScreen(tester, user: _particulier);
      final cubit = cubitOf(tester);

      // Écran 1 : les deux villes.
      expect(find.text('Où allez-vous ?'), findsOneWidget);
      cubit.update(
        (d) => d.copyWith(
          departureCity: 'Paris',
          departureCountryCode: 'FR',
          arrivalCity: 'Dakar',
          arrivalCountryCode: 'SN',
        ),
      );
      await settle(tester);
      await tapNext(tester);

      // Écran 2 : date et heure (la date limite suit le départ).
      expect(find.text('Quand partez-vous ?'), findsOneWidget);
      cubit.update(
        (d) => d.copyWith(
          departureDate: _date,
          departureTime: const TimeOfDay(hour: 10, minute: 0),
        ),
      );
      await settle(tester);
      await tapNext(tester);

      // Écran 3 : adresse de remise, à Paris.
      expect(find.text('Où vous remet-on les colis ?'), findsOneWidget);
      cubit.update((d) => d.copyWith(pickup: kPickup));
      await settle(tester);
      await tapNext(tester);

      // Écran 4 : adresse de retrait, à Dakar, et modalités.
      expect(find.text('Où récupère-t-on les colis ?'), findsOneWidget);
      cubit.update((d) => d.copyWith(delivery: kDelivery));
      await tester.enterText(
        find.byKey(const Key('places-notes')),
        'Appelez-moi en arrivant',
      );
      await settle(tester);
      await tapNext(tester);

      // Écran 5 : kilos.
      expect(find.text('Combien de kilos emportez-vous ?'), findsOneWidget);
      await settle(tester);
      await tester.tap(find.byKey(const Key('capacity-kg-increase')));
      await settle(tester);
      expect(cubit.state.data.availableKg, 24);
      await tapNext(tester);

      // Écran 6 : prix au kilo (le prix de la route est conseillé).
      expect(find.text('À quel prix le kilo ?'), findsOneWidget);
      await settle(tester);
      expect(cubit.state.data.pricePerKg, 9);
      await tapNext(tester);

      // Écran 7 : prix par article, écartés.
      expect(find.text('Des prix par article ?'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('item-prices-decline')));
      await tester.tap(find.byKey(const Key('item-prices-decline')));
      await settle(tester);

      // Écran 8 : un contenu accepté, puis le récapitulatif.
      expect(find.text('Que prenez-vous dans votre valise ?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('content-accepted-Livres')));
      await settle(tester);
      await tapNext(tester);

      // Écran 9 : publication.
      expect(find.text('Tout est bon ?'), findsOneWidget);
      // « Publier le trajet » ouvre la feuille du résumé complet, où
      // « Publier mon trajet » publie.
      await tester.tap(find.byKey(const Key('summary-publish-open')));
      await settle(tester);
      expect(find.text('Publier mon trajet'), findsOneWidget);
      _expectButtonsOneLine(tester, 'feuille de confirmation');
      await tester.tap(find.byKey(const Key('summary-publish')));
      await settle(tester);

      final sent = verify(() => announcementBloc.add(captureAny())).captured;
      expect(sent, hasLength(1));
      final request = sent.single as AnnouncementCreateRequested;
      expect(request.departureCity, 'Paris');
      expect(request.arrivalCity, 'Dakar');
      expect(request.availableKg, 24);
      expect(request.pricePerKg, 9);
      expect(request.transportMode, TransportMode.plane);
      expect(request.capacityUnit, 'KG_EXACT');
      expect(request.acceptedContentTypes, contains('Livres'));
      expect(request.description, 'Appelez-moi en arrivant');
      expect(request.departureStoreId, isNull);
      expect(request.carrierId, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('full happy path company with store and carrier', (
      tester,
    ) async {
      when(
        () => storesRepository.listStores(),
      ).thenAnswer((_) async => [_parisStore, _dakarStore]);
      when(() => announcements.getMyAnnouncements()).thenAnswer(
        (_) async => (
          announcements: [
            AnnouncementModel(
              id: 't1',
              travelerId: 'co',
              departureCity: 'Paris',
              arrivalCity: 'Dakar',
              departureDate: DateTime(2026, 11),
              availableKg: 10,
              totalKg: 10,
              pricePerKg: 5,
              status: 'ACTIVE',
              createdAt: DateTime(2026),
              updatedAt: DateTime(2026),
              carrier: const TripCarrierModel(id: 'a', displayName: 'Awa Diop'),
            ),
          ],
          totalElements: 1,
        ),
      );
      await pumpScreen(tester, user: _societe);
      final cubit = cubitOf(tester);

      // Écran 1 : villes puis porteur (puce de l'équipe récente).
      cubit.update(
        (d) => d.copyWith(
          departureCity: 'Paris',
          departureCountryCode: 'FR',
          arrivalCity: 'Dakar',
          arrivalCountryCode: 'SN',
        ),
      );
      await settle(tester);
      await settle(tester);
      await tester.tap(find.byKey(const Key('carrier-chip-a')));
      await settle(tester);
      expect(cubit.state.data.carrierId, 'a');
      await tapNext(tester);

      // Écran 2.
      cubit.update(
        (d) => d.copyWith(
          departureDate: _date,
          departureTime: const TimeOfDay(hour: 10, minute: 0),
        ),
      );
      await settle(tester);
      await tapNext(tester);

      // Écrans 3 et 4 : un seul magasin par ville, choisi d'office.
      expect(find.text('Vos magasins'), findsOneWidget);
      await settle(tester);
      expect(cubit.state.data.pickup, isA<StoreAddressData>());
      await tapNext(tester);
      expect(find.text('Vos magasins'), findsOneWidget);
      await settle(tester);
      expect(cubit.state.data.delivery, isA<StoreAddressData>());
      await tapNext(tester);

      // Écrans 5 à 8 : réglages d'office, contenu facultatif passé.
      expect(find.text('Combien de kilos emportez-vous ?'), findsOneWidget);
      await settle(tester);
      await tapNext(tester);
      expect(find.text('À quel prix le kilo ?'), findsOneWidget);
      await settle(tester);
      await tapNext(tester);
      expect(find.text('Des prix par article ?'), findsOneWidget);
      await settle(tester);
      await tapNext(tester);
      expect(find.text('Que prenez-vous dans votre valise ?'), findsOneWidget);
      await tester.tap(find.text('Passer'));
      await settle(tester);

      // Écran 9 : publication.
      expect(find.text('Tout est bon ?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('summary-publish-open')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('summary-publish')));
      await settle(tester);

      final sent = verify(() => announcementBloc.add(captureAny())).captured;
      expect(sent, hasLength(1));
      final request = sent.single as AnnouncementCreateRequested;
      expect(request.departureStoreId, 'm1');
      expect(request.arrivalStoreId, 'm2');
      expect(request.carrierId, 'a');
      expect(request.transportMode, TransportMode.plane);
      expect(request.capacityUnit, 'KG_EXACT');
      expect(tester.takeException(), isNull);
    });
  });
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}
