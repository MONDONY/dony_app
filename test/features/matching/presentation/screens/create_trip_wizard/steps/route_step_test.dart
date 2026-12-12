import 'package:bloc_test/bloc_test.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/bloc/city_search_event.dart';
import 'package:dony/features/city/bloc/city_search_state.dart';
import 'package:dony/features/city/data/city_model.dart';
import 'package:dony/features/company_stores/bloc/carrier_picker_cubit.dart';
import 'package:dony/features/company_stores/data/models/carrier_candidate_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_company_trips_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/trip_carrier.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/route_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../../../helpers/mock_recent_city_store.dart';
import '../../../widgets/trip_owner/trip_card_harness.dart' show loadAppFonts;

class _MockCitySearchBloc extends MockBloc<CitySearchEvent, CitySearchState>
    implements CitySearchBloc {}

class _MockStoresRepo extends Mock implements CompanyStoresRepository {}

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

CarrierCandidateModel _c(String id, String name) =>
    CarrierCandidateModel(id: id, name: name, username: name.toLowerCase());

AnnouncementModel _trip(String id, String carrierId, DateTime date) =>
    AnnouncementModel(
      id: id,
      travelerId: 'co',
      departureCity: 'Paris',
      arrivalCity: 'Dakar',
      departureDate: date,
      availableKg: 10,
      totalKg: 10,
      pricePerKg: 5,
      status: 'ACTIVE',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      carrier: TripCarrierModel(id: carrierId, displayName: carrierId),
    );

const _lyon = CityModel(
  name: 'Lyon',
  countryCode: 'FR',
  countryName: 'France',
  lat: 45.76,
  lng: 4.83,
);

const _paris = TripWizardData(
  departureCity: 'Paris',
  departureCountryCode: 'FR',
  arrivalCity: 'Dakar',
  arrivalCountryCode: 'SN',
);

void main() {
  late _MockStoresRepo stores;
  late _MockAnnouncements announcements;
  late _MockAnalytics analytics;

  setUpAll(() async {
    registerCityFallbackValues();
    await loadAppFonts();
  });

  setUp(() {
    registerFakeRecentCityStore();
    stores = _MockStoresRepo();
    announcements = _MockAnnouncements();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(() => announcements.getMyAnnouncements()).thenAnswer(
      (_) async => (announcements: <AnnouncementModel>[], totalElements: 0),
    );
    for (final unregister in [
      () => getIt.isRegistered<CarrierPickerCubit>()
          ? getIt.unregister<CarrierPickerCubit>()
          : null,
      () => getIt.isRegistered<AnnouncementRepository>()
          ? getIt.unregister<AnnouncementRepository>()
          : null,
    ]) {
      unregister();
    }
    getIt
      ..registerFactoryParam<CarrierPickerCubit, CarrierPickerArgs, void>(
        (args, _) => CarrierPickerCubit(stores, analytics),
      )
      ..registerSingleton<AnnouncementRepository>(announcements);
  });

  tearDown(() {
    unregisterFakeRecentCityStore();
    if (getIt.isRegistered<CarrierPickerCubit>()) {
      getIt.unregister<CarrierPickerCubit>();
    }
    if (getIt.isRegistered<AnnouncementRepository>()) {
      getIt.unregister<AnnouncementRepository>();
    }
  });

  CitySearchBloc cityBloc([
    CitySearchState initial = const CitySearchInitial(),
  ]) {
    final b = _MockCitySearchBloc();
    whenListen(b, const Stream<CitySearchState>.empty(), initialState: initial);
    return b;
  }

  Future<TripWizardCubit> pump(
    WidgetTester tester, {
    TripWizardData data = const TripWizardData(),
    bool isCompany = false,
    Locale locale = AppL10n.fr,
    double width = 360,
    CitySearchState cities = const CitySearchInitial(),
    ValueNotifier<bool>? visible,
  }) async {
    tester.view.physicalSize = Size(width * 3, 800 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final cubit = TripWizardCubit(
      null,
      isCompany: isCompany,
      isGpPro: false,
      initialData: data,
    );
    addTearDown(cubit.close);
    final shown = visible ?? ValueNotifier<bool>(true);
    // Comme l'écran du parcours : l'équipe et les derniers trajets d'une
    // société sont fournis au-dessus des écrans, lus une fois.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: cubit),
              if (isCompany && getIt.isRegistered<CarrierPickerCubit>())
                BlocProvider<CarrierPickerCubit>(
                  create: (_) => getIt<CarrierPickerCubit>(
                    param1: const CarrierPickerArgs(),
                  )..load(isCompany: true),
                ),
              if (isCompany)
                BlocProvider<TripWizardCompanyTripsCubit>(
                  create: (_) =>
                      TripWizardCompanyTripsCubit(announcements)..load(),
                ),
            ],
            child: ValueListenableBuilder<bool>(
              valueListenable: shown,
              builder: (context, on, _) => on
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: RouteStep(
                        departureCityBloc: cityBloc(cities),
                        arrivalCityBloc: cityBloc(cities),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    // Équipe puis derniers trajets : chaque lecture rend une image.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    return cubit;
  }

  Future<void> settle(WidgetTester tester) =>
      tester.pump(const Duration(milliseconds: 400));

  group('villes', () {
    testWidgets('shows title, subtitle and the two rows', (tester) async {
      await pump(tester, data: _paris);
      expect(find.text('Où allez-vous ?'), findsOneWidget);
      expect(
        find.text('Les expéditeurs vous trouvent par ces deux villes.'),
        findsOneWidget,
      );
      expect(find.text('Paris'), findsOneWidget);
      expect(find.text('Dakar'), findsOneWidget);
      expect(find.byKey(const Key('route-carrier-block')), findsNothing);
    });

    testWidgets('swap exchanges departure and arrival', (tester) async {
      final cubit = await pump(tester, data: _paris);
      await tester.tap(find.byKey(const Key('swap-route-cities')));
      await settle(tester);

      final d = cubit.state.data;
      expect(d.departureCity, 'Dakar');
      expect(d.departureCountryCode, 'SN');
      expect(d.arrivalCity, 'Paris');
      expect(d.arrivalCountryCode, 'FR');
      // Les champs suivent : Dakar en tête de carte.
      final dep = tester.getTopLeft(find.text('Dakar')).dy;
      final arr = tester.getTopLeft(find.text('Paris')).dy;
      expect(dep, lessThan(arr));
    });

    testWidgets('swap with one empty city moves it to the other row', (
      tester,
    ) async {
      final cubit = await pump(
        tester,
        data: const TripWizardData(
          departureCity: 'Paris',
          departureCountryCode: 'FR',
        ),
      );
      await tester.tap(find.byKey(const Key('swap-route-cities')));
      await settle(tester);
      expect(cubit.state.data.departureCity, isNull);
      expect(cubit.state.data.arrivalCity, 'Paris');
    });

    testWidgets('picking cities stores names and country codes', (
      tester,
    ) async {
      final cubit = await pump(tester, cities: const CitySearchLoaded([_lyon]));
      await tester.enterText(
        find.byKey(const Key('departureCityField')),
        'lyon',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 400));
      expect(cubit.state.data.departureCity, 'Lyon');
      expect(cubit.state.data.departureCountryCode, 'FR');

      await tester.enterText(find.byKey(const Key('arrivalCityField')), 'LYON');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump(const Duration(milliseconds: 400));
      expect(cubit.state.data.arrivalCity, 'Lyon');
      expect(cubit.state.data.arrivalCountryCode, 'FR');
    });

    testWidgets('swap button hides while suggestions are open', (tester) async {
      // Superposé à la liste, le bouton volerait le tap d'une suggestion.
      await pump(tester, cities: const CitySearchLoaded([_lyon]));
      expect(find.byKey(const Key('swap-route-cities')), findsNothing);
      expect(find.text('Lyon'), findsWidgets);
    });

    testWidgets('emptying a field clears city and country code', (
      tester,
    ) async {
      final cubit = await pump(tester, data: _paris);
      await tester.enterText(find.byKey(const Key('departureCityField')), '');
      await tester.pump(const Duration(milliseconds: 400));
      expect(cubit.state.data.departureCity, isNull);
      expect(cubit.state.data.departureCountryCode, isNull);
      expect(cubit.state.data.arrivalCity, 'Dakar');

      await tester.enterText(find.byKey(const Key('arrivalCityField')), '');
      await tester.pump(const Duration(milliseconds: 400));
      expect(cubit.state.data.arrivalCity, isNull);
      expect(cubit.state.data.arrivalCountryCode, isNull);
    });

    testWidgets('missing arrival shows orange frame and message '
        "'Choisissez la ville d'arrivée'", (tester) async {
      final cubit = await pump(
        tester,
        data: const TripWizardData(
          departureCity: 'Paris',
          departureCountryCode: 'FR',
        ),
      );
      expect(find.text("Choisissez la ville d'arrivée"), findsNothing);
      expect(cubit.next(cardUsable: false, mobileMoneyUsable: false), isFalse);
      await settle(tester);

      expect(find.text("Choisissez la ville d'arrivée"), findsOneWidget);
      final border = tester.widget<DecoratedBox>(
        find.byKey(const Key('missing-field-border')),
      );
      final side = ((border.decoration as BoxDecoration).border! as Border).top;
      expect(side.color, DonyColors.terra500);
      expect(side.width, 2);
    });

    testWidgets('missing departure and both cities have their own message', (
      tester,
    ) async {
      final cubit = await pump(
        tester,
        data: const TripWizardData(
          arrivalCity: 'Dakar',
          arrivalCountryCode: 'SN',
        ),
      );
      cubit.next(cardUsable: false, mobileMoneyUsable: false);
      await settle(tester);
      expect(find.text('Choisissez la ville de départ'), findsOneWidget);

      cubit.update((d) => d.copyWith(arrivalCity: null));
      cubit.next(cardUsable: false, mobileMoneyUsable: false);
      await settle(tester);
      expect(
        find.text("Choisissez les villes de départ et d'arrivée"),
        findsOneWidget,
      );
    });

    testWidgets('the message goes away once the cities are filled', (
      tester,
    ) async {
      final cubit = await pump(
        tester,
        data: _paris.copyWith(arrivalCity: null),
      );
      cubit.next(cardUsable: false, mobileMoneyUsable: false);
      await settle(tester);
      expect(find.text("Choisissez la ville d'arrivée"), findsOneWidget);
      cubit.update((d) => d.copyWith(arrivalCity: 'Dakar'));
      await settle(tester);
      expect(find.text("Choisissez la ville d'arrivée"), findsNothing);
    });
  });

  group('porteur', () {
    final team = [
      _c('a', 'Awa'),
      _c('b', 'Bakary'),
      _c('c', 'Cheick'),
      _c('d', 'Daouda'),
      _c('e', 'Eloi'),
    ];

    testWidgets('company with candidates shows quick picker', (tester) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => team);
      final cubit = await pump(tester, data: _paris, isCompany: true);

      expect(find.text('Qui fait ce voyage ?'), findsOneWidget);
      expect(find.text('La société'), findsOneWidget);
      expect(find.text("Toute l'équipe (5)"), findsOneWidget);
      expect(
        find.text(
          'Le porteur reçoit les colis et les notifications du trajet.',
        ),
        findsOneWidget,
      );
      // « La société » est choisie par défaut.
      expect(cubit.state.data.carrierId, isNull);
    });

    testWidgets('choosing a recent carrier stores its id; company resets it', (
      tester,
    ) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => team);
      when(() => announcements.getMyAnnouncements()).thenAnswer(
        (_) async => (
          announcements: [
            _trip('t1', 'c', DateTime(2026)),
            _trip('t2', 'a', DateTime(2026, 2)),
          ],
          totalElements: 2,
        ),
      );
      final cubit = await pump(tester, data: _paris, isCompany: true);

      expect(find.byKey(const Key('carrier-chip-a')), findsOneWidget);
      expect(find.byKey(const Key('carrier-chip-c')), findsOneWidget);
      expect(find.byKey(const Key('carrier-chip-b')), findsNothing);

      await tester.tap(find.byKey(const Key('carrier-chip-c')));
      await settle(tester);
      expect(cubit.state.data.carrierId, 'c');

      await tester.tap(find.byKey(const Key('carrier-chip-company')));
      await settle(tester);
      expect(cubit.state.data.carrierId, isNull);
    });

    testWidgets('choosing in the search sheet stores the id', (tester) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => team);
      final cubit = await pump(tester, data: _paris, isCompany: true);

      await tester.tap(find.byKey(const Key('carrier-chip-team')));
      await tester.pumpAndSettle();
      expect(find.text('Toute l\'équipe · 5 personnes'), findsOneWidget);
      await tester.tap(find.byKey(const Key('carrier-row-d')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('carrier-sheet-choose')));
      await tester.pumpAndSettle();
      expect(cubit.state.data.carrierId, 'd');
      expect(find.byKey(const Key('carrier-chip-d')), findsOneWidget);
    });

    testWidgets('a stale carrier id is reset once the team is ready', (
      tester,
    ) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => team);
      final cubit = await pump(
        tester,
        data: _paris.copyWith(carrierId: 'ghost'),
        isCompany: true,
      );
      expect(cubit.state.data.carrierId, isNull);
    });

    testWidgets('a carrier still in the team is kept', (tester) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => team);
      final cubit = await pump(
        tester,
        data: _paris.copyWith(carrierId: 'b'),
        isCompany: true,
      );
      expect(cubit.state.data.carrierId, 'b');
      expect(find.byKey(const Key('carrier-chip-b')), findsOneWidget);
    });

    testWidgets('a carrier id is reset when the team ends up empty', (
      tester,
    ) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => []);
      final cubit = await pump(
        tester,
        data: _paris.copyWith(carrierId: 'ghost'),
        isCompany: true,
      );
      expect(cubit.state.data.carrierId, isNull);
    });

    testWidgets('a carrier id is kept when the team cannot be read', (
      tester,
    ) async {
      when(
        () => stores.listCarrierCandidates(),
      ).thenThrow(const ServerException());
      final cubit = await pump(
        tester,
        data: _paris.copyWith(carrierId: 'ghost'),
        isCompany: true,
      );
      expect(cubit.state.data.carrierId, 'ghost');
      expect(find.byKey(const Key('route-carrier-block')), findsNothing);
    });

    testWidgets('choosing the company in the sheet clears the carrier', (
      tester,
    ) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => team);
      final cubit = await pump(
        tester,
        data: _paris.copyWith(carrierId: 'd'),
        isCompany: true,
      );
      await tester.tap(find.byKey(const Key('carrier-chip-team')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('carrier-recent-company')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('carrier-sheet-choose')));
      await tester.pumpAndSettle();
      expect(cubit.state.data.carrierId, isNull);
    });

    testWidgets('small team: all as chips, no team chip', (tester) async {
      when(
        () => stores.listCarrierCandidates(),
      ).thenAnswer((_) async => team.take(3).toList());
      await pump(tester, data: _paris, isCompany: true);
      expect(find.byKey(const Key('carrier-chip-a')), findsOneWidget);
      expect(find.byKey(const Key('carrier-chip-c')), findsOneWidget);
      expect(find.byKey(const Key('carrier-chip-team')), findsNothing);
    });

    testWidgets('previous trips unreadable: still proposes the team', (
      tester,
    ) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => team);
      when(
        () => announcements.getMyAnnouncements(),
      ).thenThrow(const ServerException());
      await pump(tester, data: _paris, isCompany: true);
      expect(find.byKey(const Key('carrier-chip-company')), findsOneWidget);
      expect(find.byKey(const Key('carrier-chip-team')), findsOneWidget);
    });

    testWidgets('particulier or company without candidates hides it', (
      tester,
    ) async {
      // Particulier : aucun appel à l'équipe.
      await pump(tester, data: _paris);
      expect(find.byKey(const Key('route-carrier-block')), findsNothing);
      verifyNever(() => stores.listCarrierCandidates());
      verifyNever(() => announcements.getMyAnnouncements());
    });

    testWidgets('company without candidates hides it', (tester) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => []);
      await pump(tester, data: _paris, isCompany: true);
      expect(find.byKey(const Key('route-carrier-block')), findsNothing);
      expect(find.text('Qui fait ce voyage ?'), findsNothing);
    });

    testWidgets('carrier load failure hides it', (tester) async {
      when(
        () => stores.listCarrierCandidates(),
      ).thenThrow(const ServerException());
      await pump(tester, data: _paris, isCompany: true);
      expect(find.byKey(const Key('route-carrier-block')), findsNothing);
    });

    testWidgets('hidden when the cubit is not registered', (tester) async {
      getIt.unregister<CarrierPickerCubit>();
      await pump(tester, data: _paris, isCompany: true);
      expect(find.byKey(const Key('route-carrier-block')), findsNothing);
    });

    testWidgets('team and recent trips are read once across visits', (
      tester,
    ) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => team);
      final visible = ValueNotifier<bool>(true);
      addTearDown(visible.dispose);
      await pump(tester, data: _paris, isCompany: true, visible: visible);
      expect(find.byKey(const Key('route-carrier-block')), findsOneWidget);

      visible.value = false;
      await settle(tester);
      visible.value = true;
      await settle(tester);
      await settle(tester);

      expect(find.byKey(const Key('route-carrier-block')), findsOneWidget);
      verify(() => stores.listCarrierCandidates()).called(1);
      verify(() => announcements.getMyAnnouncements()).called(1);
    });

    testWidgets('fits at 360 dp in EN with no overflow', (tester) async {
      when(() => stores.listCarrierCandidates()).thenAnswer((_) async => team);
      await pump(tester, data: _paris, isCompany: true, locale: AppL10n.en);
      expect(tester.takeException(), isNull);
      expect(find.text('Who is making this trip?'), findsOneWidget);
      expect(find.text('Whole team (5)'), findsOneWidget);
    });
  });
}
