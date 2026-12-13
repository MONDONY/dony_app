import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/trip_stores_cubit.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_address_suggestions_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/address_suggestion.dart';
import 'package:dony/features/matching/data/models/announcement_model.dart';
import 'package:dony/features/matching/data/models/store_address_data.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/places_step.dart';
import 'package:dony/features/pickup_addresses/data/models/pickup_address.dart';
import 'package:dony/features/pickup_addresses/data/repositories/pickup_address_repository.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../../../widgets/trip_owner/trip_card_harness.dart' show loadAppFonts;

class _MockPickups extends Mock implements PickupAddressRepository {}

class _MockAnnouncements extends Mock implements AnnouncementRepository {}

class _MockStoresRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockService extends Mock implements AddressAutocompleteService {}

class _MockGeolocator extends Mock
    with MockPlatformInterfaceMixin
    implements GeolocatorPlatform {}

const _parisNew = AddressData(
  label: '12 rue de la Paix, 75002 Paris',
  lat: 48.8686,
  lng: 2.3318,
  city: 'Paris',
);
const _parisOld = AddressData(
  label: 'Gare de Lyon, Paris',
  lat: 48.844,
  lng: 2.374,
  city: 'Paris',
);
const _dakar = AddressData(
  label: 'Almadies, Dakar',
  lat: 14.74,
  lng: -17.52,
  city: 'Dakar',
);

TripWizardData _route({String from = 'Paris', String to = 'Dakar'}) =>
    TripWizardData(
      departureCity: from,
      departureCountryCode: 'FR',
      arrivalCity: to,
      arrivalCountryCode: 'SN',
    );

AnnouncementModel _trip(
  String id, {
  AddressData? pickup,
  AddressData? delivery,
  required DateTime createdAt,
}) => AnnouncementModel(
  id: id,
  travelerId: 'me',
  departureCity: 'Paris',
  arrivalCity: 'Dakar',
  departureDate: DateTime(2027),
  availableKg: 10,
  totalKg: 10,
  pricePerKg: 5,
  status: 'ACTIVE',
  createdAt: createdAt,
  updatedAt: createdAt,
  pickupAddress: pickup,
  deliveryAddress: delivery,
);

StoreModel _store(String id, String city) => StoreModel(
  id: id,
  name: 'Boutique $id',
  addressLabel: '$id avenue du Commerce, $city',
  city: city,
  lat: 40.0 + id.length + (id == 'b' ? 1 : 0),
  lng: 3.0,
);

Position _position() => Position(
  latitude: 48.8566,
  longitude: 2.3522,
  timestamp: DateTime(2026),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

void main() {
  late _MockPickups pickups;
  late _MockAnnouncements announcements;
  late _MockStoresRepository storesRepository;
  late _MockAnalytics analytics;
  late _MockService service;
  late _MockGeolocator geolocator;

  late TripWizardCubit wizard;
  late TripAddressSuggestionsCubit suggestions;
  late TripStoresCubit stores;

  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(const LocationSettings());
  });

  setUp(() {
    pickups = _MockPickups();
    announcements = _MockAnnouncements();
    storesRepository = _MockStoresRepository();
    analytics = _MockAnalytics();
    service = _MockService();
    geolocator = _MockGeolocator();
    GeolocatorPlatform.instance = geolocator;
    when(() => pickups.getAll()).thenAnswer((_) async => const []);
    when(() => announcements.getMyAnnouncements()).thenAnswer(
      (_) async => (
        announcements: [
          _trip(
            'new',
            createdAt: DateTime(2026, 9),
            pickup: _parisNew,
            delivery: _dakar,
          ),
          _trip('old', createdAt: DateTime(2026, 3), pickup: _parisOld),
        ],
        totalElements: 2,
      ),
    );
    when(() => storesRepository.listStores()).thenAnswer((_) async => const []);
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  Future<void> settle(WidgetTester tester) =>
      tester.pump(const Duration(milliseconds: 400));

  Future<void> pump(
    WidgetTester tester, {
    TripWizardData data = const TripWizardData(),
    TripAddressSide side = TripAddressSide.pickup,
    bool isCompany = false,
    bool withSuggestions = true,
    String? lockedStore,
    Locale locale = AppL10n.fr,
    double width = 360,
    double height = 3200,
    double keyboard = 0,
  }) async {
    tester.view.physicalSize = Size(width * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    if (keyboard > 0) {
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * 3);
    }
    addTearDown(tester.view.reset);
    wizard = TripWizardCubit(analytics, isCompany: isCompany, isGpPro: false)
      ..update((_) => data)
      ..goTo(
        side == TripAddressSide.pickup
            ? TripWizardStep.pickup
            : TripWizardStep.delivery,
      );
    suggestions = TripAddressSuggestionsCubit(
      pickups,
      announcements,
      analytics,
    );
    stores = TripStoresCubit(storesRepository, analytics);
    if (lockedStore != null) {
      stores.lockFromError(NetworkException('verrou', code: lockedStore));
    }
    unawaited(stores.load(isCompany: isCompany));
    addTearDown(wizard.close);
    addTearDown(suggestions.close);
    addTearDown(stores.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: wizard),
              if (withSuggestions) ...[
                BlocProvider.value(value: suggestions),
                BlocProvider.value(value: stores),
              ],
            ],
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              // Une clé neuve à chaque montage : un second `pump` dans le même
              // test repart d'un écran neuf, comme le parcours (une clé par
              // écran).
              child: PlacesStep(
                key: UniqueKey(),
                side: side,
                autocompleteService: service,
              ),
            ),
          ),
        ),
      ),
    );
    // Lecture des magasins et des adresses, puis première carte choisie.
    await settle(tester);
    await settle(tester);
    await settle(tester);
  }

  void verifyChosen(String side, String source, {int times = 1}) => verify(
    () => analytics.logEvent(
      AnalyticsEvents.tripAddressOptionChosen,
      properties: {'side': side, 'source': source},
    ),
  ).called(times);

  void verifyNoChosen() => verifyNever(
    () => analytics.logEvent(
      AnalyticsEvents.tripAddressOptionChosen,
      properties: any(named: 'properties'),
    ),
  );

  group('cartes', () {
    testWidgets('departure screen: first option preselected', (tester) async {
      await pump(tester, data: _route());

      expect(wizard.state.data.pickup, _parisNew);
      // Un écran par ville : l'arrivée attend son propre écran.
      expect(wizard.state.data.delivery, isNull);
      expect(find.text('Où vous remet-on les colis ?'), findsOneWidget);
      expect(find.text('À Paris, le jour du départ.'), findsOneWidget);
      expect(find.text('Vos adresses'), findsOneWidget);
      expect(find.text('Vos magasins'), findsNothing);
      expect(find.text('dernière utilisée'), findsOneWidget);
      expect(find.text('12 rue de la Paix'), findsOneWidget);
      expect(find.text('Gare de Lyon'), findsOneWidget);
      expect(find.byKey(const Key('places-delivery-block')), findsNothing);
      // Pas de modalités au départ : elles sont sur l'écran de l'arrivée.
      expect(find.byKey(const Key('places-notes')), findsNothing);
      // Une présélection n'est pas un choix du voyageur : rien n'est mesuré.
      verifyNoChosen();
    });

    testWidgets('arrival screen: first option preselected', (tester) async {
      await pump(tester, data: _route(), side: TripAddressSide.delivery);

      expect(wizard.state.data.delivery, _dakar);
      expect(wizard.state.data.pickup, isNull);
      expect(find.text('Où récupère-t-on les colis ?'), findsOneWidget);
      expect(find.text('À Dakar, à votre arrivée.'), findsOneWidget);
      expect(find.text('Almadies'), findsOneWidget);
      expect(find.text('dernière utilisée'), findsOneWidget);
      expect(find.byKey(const Key('places-pickup-block')), findsNothing);
      expect(find.byKey(const Key('places-notes')), findsOneWidget);
      verifyNoChosen();
    });

    testWidgets('preselection never overwrites an existing choice', (
      tester,
    ) async {
      await pump(tester, data: _route().copyWith(pickup: _parisOld));

      expect(wizard.state.data.pickup, _parisOld);
      expect(wizard.state.data.delivery, isNull);
      // Le choix hors de la première carte reste montré comme choisi.
      expect(find.byKey(const Key('places-pickup-option-1')), findsOneWidget);
    });

    testWidgets('tapping another option selects it and reports it', (
      tester,
    ) async {
      await pump(tester, data: _route());

      await tester.tap(find.byKey(const Key('places-pickup-option-1')));
      await settle(tester);

      expect(wizard.state.data.pickup, _parisOld);
      verifyChosen('pickup', 'recent');

      // Retoucher la carte déjà choisie ne remesure rien.
      await tester.tap(find.byKey(const Key('places-pickup-option-1')));
      await settle(tester);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.tripAddressOptionChosen,
          properties: {'side': 'pickup', 'source': 'recent'},
        ),
      );
    });

    testWidgets('saved address is proposed and reported as saved', (
      tester,
    ) async {
      when(() => announcements.getMyAnnouncements()).thenAnswer(
        (_) async => (announcements: <AnnouncementModel>[], totalElements: 0),
      );
      when(() => pickups.getAll()).thenAnswer(
        (_) async => [
          const PickupAddress(
            id: 's1',
            label: 'Chez moi',
            street: '4 rue des Lilas',
            postalCode: '75020',
            city: 'Paris',
            country: 'FR',
            latitude: 48.87,
            longitude: 2.4,
            isDefault: true,
          ),
        ],
      );
      await pump(tester, data: _route(to: 'Bamako'));

      expect(
        wizard.state.data.pickup?.label,
        'Chez moi, 4 rue des Lilas, '
        '75020, Paris',
      );
      expect(wizard.state.data.pickup?.city, 'Paris');
      // La carte n'est pas « dernière utilisée » : aucun trajet.
      expect(find.text('dernière utilisée'), findsNothing);
    });

    testWidgets('reading failures leave search and position, no cards', (
      tester,
    ) async {
      when(() => pickups.getAll()).thenThrow(Exception('boom'));
      when(
        () => announcements.getMyAnnouncements(),
      ).thenThrow(Exception('boom'));
      await pump(tester, data: _route());

      expect(wizard.state.data.pickup, isNull);
      expect(find.byKey(const Key('places-pickup-search')), findsOneWidget);
      expect(find.byKey(const Key('places-delivery-search')), findsNothing);
      expect(find.byKey(const Key('places-pickup-position')), findsOneWidget);
      expect(find.text('Vos adresses'), findsNothing);
      expect(find.byKey(const Key('places-pickup-option-0')), findsNothing);
      expect(find.byKey(const Key('places-pickup-other')), findsNothing);
      expect(
        find.text('Chercher un quartier, une rue à Paris'),
        findsOneWidget,
      );
    });

    testWidgets('without the suggestions cubit the screen still works', (
      tester,
    ) async {
      await pump(tester, data: _route(), withSuggestions: false);

      expect(find.byKey(const Key('places-pickup-search')), findsOneWidget);
      expect(wizard.state.data.pickup, isNull);

      await pump(
        tester,
        data: _route(),
        side: TripAddressSide.delivery,
        withSuggestions: false,
      );
      expect(find.byKey(const Key('places-delivery-search')), findsOneWidget);
      expect(wizard.state.data.delivery, isNull);
    });

    testWidgets('without cities the subtitles stay generic', (tester) async {
      await pump(tester);

      expect(find.text('Le jour du départ.'), findsOneWidget);
      expect(find.text('Chercher un quartier, une rue'), findsOneWidget);

      await pump(tester, side: TripAddressSide.delivery);
      expect(find.text('À votre arrivée.'), findsOneWidget);
      expect(find.text('Chercher un quartier, une rue'), findsOneWidget);
    });

    testWidgets('a city with its country keeps only the city name', (
      tester,
    ) async {
      await pump(tester, data: _route(from: 'Abidjan, Côte d’Ivoire'));

      expect(find.text('À Abidjan, le jour du départ.'), findsOneWidget);
    });
  });

  group('position et autre adresse', () {
    void allowLocation() {
      when(
        () => geolocator.checkPermission(),
      ).thenAnswer((_) async => LocationPermission.always);
      when(
        () => geolocator.getCurrentPosition(
          locationSettings: any(named: 'locationSettings'),
        ),
      ).thenAnswer((_) async => _position());
    }

    testWidgets('my position fills departure', (tester) async {
      allowLocation();
      when(() => service.reverseGeocode(any(), any())).thenAnswer(
        (_) async => const AddressData(
          label: '5 rue Oberkampf, Paris',
          lat: 48.8566,
          lng: 2.3522,
        ),
      );
      await pump(tester, data: _route(from: 'Lyon'));
      expect(wizard.state.data.pickup, isNull);

      await tester.tap(find.byKey(const Key('places-pickup-position')));
      await settle(tester);
      await settle(tester);

      expect(wizard.state.data.pickup?.label, '5 rue Oberkampf, Paris');
      verifyChosen('pickup', 'position');
      // Une adresse hors cartes s'affiche comme choisie, sous « Vos
      // adresses ».
      expect(find.byKey(const Key('places-pickup-current')), findsOneWidget);
      expect(find.text('Vos adresses'), findsOneWidget);
      expect(find.byKey(const Key('places-pickup-search')), findsNothing);
    });

    testWidgets('my position without address falls back on coordinates', (
      tester,
    ) async {
      allowLocation();
      when(
        () => service.reverseGeocode(any(), any()),
      ).thenAnswer((_) async => null);
      await pump(tester, data: _route(from: 'Lyon'));

      await tester.tap(find.byKey(const Key('places-pickup-position')));
      await settle(tester);
      await settle(tester);

      expect(wizard.state.data.pickup?.label, 'Position GPS (48.8566, 2.3522)');
    });

    testWidgets('position works next to cards too', (tester) async {
      allowLocation();
      when(() => service.reverseGeocode(any(), any())).thenAnswer(
        (_) async => const AddressData(
          label: 'Place de la Nation, Paris',
          lat: 48.848,
          lng: 2.395,
        ),
      );
      await pump(tester, data: _route());

      await tester.tap(find.byKey(const Key('places-pickup-position')));
      await settle(tester);
      await settle(tester);

      expect(wizard.state.data.pickup?.label, 'Place de la Nation, Paris');
      // Les cartes restent proposées.
      expect(find.byKey(const Key('places-pickup-option-0')), findsOneWidget);
    });

    testWidgets(
      'permission refused shows the explanation and keeps the field',
      (tester) async {
        when(
          () => geolocator.checkPermission(),
        ).thenAnswer((_) async => LocationPermission.deniedForever);
        await pump(tester, data: _route(from: 'Lyon'));

        await tester.tap(find.byKey(const Key('places-pickup-position')));
        await tester.pumpAndSettle();

        expect(
          find.text('Localisation définitivement refusée'),
          findsOneWidget,
        );
        expect(wizard.state.data.pickup, isNull);
        verifyNoChosen();
      },
    );

    testWidgets('permission asked when still undecided', (tester) async {
      when(
        () => geolocator.checkPermission(),
      ).thenAnswer((_) async => LocationPermission.denied);
      when(
        () => geolocator.requestPermission(),
      ).thenAnswer((_) async => LocationPermission.denied);
      await pump(tester, data: _route(from: 'Lyon'));

      await tester.tap(find.byKey(const Key('places-pickup-position')));
      await tester.pumpAndSettle();

      verify(() => geolocator.requestPermission()).called(1);
      expect(find.text('Localisation refusée'), findsOneWidget);
    });

    testWidgets('GPS off shows its sheet', (tester) async {
      when(
        () => geolocator.checkPermission(),
      ).thenAnswer((_) async => LocationPermission.always);
      when(
        () => geolocator.getCurrentPosition(
          locationSettings: any(named: 'locationSettings'),
        ),
      ).thenThrow(Exception('gps'));
      await pump(tester, data: _route(from: 'Lyon'));

      await tester.tap(find.byKey(const Key('places-pickup-position')));
      await tester.pumpAndSettle();

      expect(find.text('GPS désactivé'), findsOneWidget);
      expect(wizard.state.data.pickup, isNull);
    });

    testWidgets('other address opens the search under the cards', (
      tester,
    ) async {
      await pump(tester, data: _route());
      expect(find.byKey(const Key('places-pickup-search')), findsNothing);

      await tester.tap(find.byKey(const Key('places-pickup-other')));
      await settle(tester);

      expect(find.byKey(const Key('places-pickup-search')), findsOneWidget);
      expect(find.byKey(const Key('places-delivery-search')), findsNothing);
    });
  });

  group('recherche', () {
    testWidgets('new city shows inline search and suggestions', (tester) async {
      when(() => service.search(any(), any())).thenAnswer(
        (_) async => const [
          AddressSuggestion(
            placeId: 'p1',
            mainText: 'Hamdallaye ACI 2000',
            secondaryText: 'Bamako, Mali',
          ),
        ],
      );
      when(
        () => service.resolvePlace(
          any(),
          any(),
          placeName: any(named: 'placeName'),
        ),
      ).thenAnswer(
        (_) async => const AddressData(
          label: 'Hamdallaye ACI 2000, Bamako, Mali',
          lat: 12.63,
          lng: -8.02,
          city: 'Bamako',
        ),
      );
      await pump(
        tester,
        data: _route(to: 'Bamako'),
        side: TripAddressSide.delivery,
      );
      expect(wizard.state.data.delivery, isNull);
      expect(
        find.text('Chercher un quartier, une rue à Bamako'),
        findsOneWidget,
      );

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('places-delivery-search')),
          matching: find.byType(TextField),
        ),
        'Hamdal',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      // La ville est jointe à la requête pour rester dans la bonne ville.
      verify(() => service.search('Hamdal, Bamako', any())).called(1);
      expect(find.text('Hamdallaye ACI 2000'), findsOneWidget);
      expect(find.text('Bamako, Mali'), findsOneWidget);

      await tester.tap(find.text('Hamdallaye ACI 2000'));
      await tester.pump();
      await tester.pump();
      await settle(tester);

      expect(
        wizard.state.data.delivery?.label,
        'Hamdallaye ACI 2000, Bamako, Mali',
      );
      verifyChosen('delivery', 'search');
      expect(find.byKey(const Key('places-delivery-search')), findsNothing);
      expect(find.byKey(const Key('places-delivery-current')), findsOneWidget);
    });

    testWidgets('one character does not query the service', (tester) async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => const []);
      await pump(
        tester,
        data: _route(to: 'Bamako'),
        side: TripAddressSide.delivery,
      );

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('places-delivery-search')),
          matching: find.byType(TextField),
        ),
        'H',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();

      verifyNever(() => service.search(any(), any()));
    });

    testWidgets('clearing the query empties the suggestions', (tester) async {
      when(() => service.search(any(), any())).thenAnswer(
        (_) async => const [
          AddressSuggestion(
            placeId: 'p1',
            mainText: 'Plateau',
            secondaryText: 'Dakar',
          ),
        ],
      );
      await pump(
        tester,
        data: _route(to: 'Bamako'),
        side: TripAddressSide.delivery,
      );
      final field = find.descendant(
        of: find.byKey(const Key('places-delivery-search')),
        matching: find.byType(TextField),
      );

      await tester.enterText(field, 'Plat');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      expect(find.text('Plateau'), findsOneWidget);

      await tester.enterText(field, '');
      await tester.pump();
      expect(find.text('Plateau'), findsNothing);
    });

    testWidgets('no result and offline messages', (tester) async {
      when(
        () => service.search(any(), any()),
      ).thenAnswer((_) async => const []);
      await pump(
        tester,
        data: _route(to: 'Bamako'),
        side: TripAddressSide.delivery,
      );
      final field = find.descendant(
        of: find.byKey(const Key('places-delivery-search')),
        matching: find.byType(TextField),
      );

      await tester.enterText(field, 'zzz');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      expect(
        find.text('Aucun résultat, essayez "Ma position actuelle"'),
        findsOneWidget,
      );

      when(() => service.search(any(), any())).thenThrow(Exception('offline'));
      await tester.enterText(field, 'aaa');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      expect(
        find.text("Connexion requise pour la recherche d'adresse"),
        findsOneWidget,
      );
      expect(
        find.text('Aucun résultat, essayez "Ma position actuelle"'),
        findsNothing,
      );
    });

    testWidgets('a place that cannot be resolved shows the offline message', (
      tester,
    ) async {
      when(() => service.search(any(), any())).thenAnswer(
        (_) async => const [
          AddressSuggestion(
            placeId: 'p1',
            mainText: 'Plateau',
            secondaryText: 'Bamako',
          ),
        ],
      );
      when(
        () => service.resolvePlace(
          any(),
          any(),
          placeName: any(named: 'placeName'),
        ),
      ).thenThrow(Exception('boom'));
      await pump(
        tester,
        data: _route(to: 'Bamako'),
        side: TripAddressSide.delivery,
      );

      await tester.enterText(
        find.descendant(
          of: find.byKey(const Key('places-delivery-search')),
          matching: find.byType(TextField),
        ),
        'Plat',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump();
      await tester.tap(find.text('Plateau'));
      await tester.pump();
      await tester.pump();

      expect(wizard.state.data.delivery, isNull);
      expect(
        find.text("Connexion requise pour la recherche d'adresse"),
        findsOneWidget,
      );
    });
  });

  group('manque', () {
    testWidgets(
      "missing delivery highlights search with 'Cherchez un quartier ou une rue à Dakar'",
      (tester) async {
        when(() => announcements.getMyAnnouncements()).thenAnswer(
          (_) async => (
            announcements: [
              _trip('t', createdAt: DateTime(2026), pickup: _parisNew),
            ],
            totalElements: 1,
          ),
        );
        await pump(
          tester,
          data: _route().copyWith(pickup: _parisNew),
          side: TripAddressSide.delivery,
        );
        expect(wizard.state.data.delivery, isNull);

        expect(
          wizard.next(cardUsable: false, mobileMoneyUsable: false),
          isFalse,
        );
        await settle(tester);
        await settle(tester);

        expect(wizard.state.highlighted, {TripWizardField.deliveryAddress});
        expect(
          find.text('Cherchez un quartier ou une rue à Dakar'),
          findsOneWidget,
        );
        expect(find.textContaining('Cherchez un quartier'), findsOneWidget);

        // Le message disparaît dès qu'une adresse est choisie.
        wizard.update((d) => d.copyWith(delivery: _dakar));
        await settle(tester);
        expect(find.textContaining('Cherchez un quartier'), findsNothing);
      },
    );

    testWidgets('missing address with cards asks to choose one', (
      tester,
    ) async {
      when(
        () => storesRepository.listStores(),
      ).thenAnswer((_) async => [_store('a', 'Paris'), _store('b', 'Paris')]);
      await pump(tester, data: _route(), isCompany: true);
      // Deux magasins à Paris : aucun n'est choisi d'office.
      expect(wizard.state.data.pickup, isNull);

      expect(wizard.next(cardUsable: false, mobileMoneyUsable: false), isFalse);
      await settle(tester);
      await settle(tester);

      expect(find.text('Choisissez une adresse à Paris'), findsOneWidget);

      await tester.tap(find.byKey(const Key('places-pickup-option-0')));
      await settle(tester);
      expect(find.text('Choisissez une adresse à Paris'), findsNothing);
    });

    testWidgets('the departure screen only asks for its own address', (
      tester,
    ) async {
      await pump(
        tester,
        data: _route(from: 'Lyon', to: 'Bamako'),
      );

      wizard.next(cardUsable: false, mobileMoneyUsable: false);
      await settle(tester);
      await settle(tester);

      expect(wizard.state.step, TripWizardStep.pickup);
      expect(wizard.state.highlighted, {TripWizardField.pickupAddress});
      expect(
        find.text('Cherchez un quartier ou une rue à Lyon'),
        findsOneWidget,
      );
      expect(
        find.text('Cherchez un quartier ou une rue à Bamako'),
        findsNothing,
      );
    });

    testWidgets('a chosen departure address moves on to the arrival', (
      tester,
    ) async {
      await pump(tester, data: _route());

      expect(wizard.next(cardUsable: false, mobileMoneyUsable: false), isTrue);
      expect(wizard.state.step, TripWizardStep.delivery);
    });
  });

  group('société', () {
    testWidgets('stores come first, tagged, under « Vos magasins »', (
      tester,
    ) async {
      when(
        () => storesRepository.listStores(),
      ).thenAnswer((_) async => [_store('a', 'Paris')]);
      await pump(tester, data: _route(), isCompany: true);

      expect(find.text('Vos magasins'), findsOneWidget);
      expect(find.text('magasin'), findsOneWidget);
      expect(find.text('Boutique a'), findsOneWidget);
      // Un seul magasin dans la ville : il est choisi d'office.
      expect(wizard.state.data.pickup, isA<StoreAddressData>());
      expect(storeIdOf(wizard.state.data.pickup), 'a');
      // Les adresses des trajets viennent après lui, sous « Vos adresses ».
      expect(find.byKey(const Key('places-pickup-option-1')), findsOneWidget);
      double top(Finder f) => tester.getTopLeft(f).dy;
      expect(
        top(find.text('Vos magasins')),
        lessThan(top(find.text('Boutique a'))),
      );
      expect(
        top(find.text('Boutique a')),
        lessThan(top(find.text('Vos adresses'))),
      );
      expect(
        top(find.text('Vos adresses')),
        lessThan(top(find.byKey(const Key('places-pickup-option-1')))),
      );
    });

    testWidgets('the arrival screen proposes the stores of the arrival city', (
      tester,
    ) async {
      when(
        () => storesRepository.listStores(),
      ).thenAnswer((_) async => [_store('a', 'Paris'), _store('d', 'Dakar')]);
      await pump(
        tester,
        data: _route(),
        side: TripAddressSide.delivery,
        isCompany: true,
      );

      expect(find.text('Boutique d'), findsOneWidget);
      expect(find.text('Boutique a'), findsNothing);
      expect(storeIdOf(wizard.state.data.delivery), 'd');

      await tester.tap(find.byKey(const Key('places-delivery-option-1')));
      await settle(tester);
      verifyChosen('delivery', 'recent');
    });

    testWidgets('several stores in the city: none is chosen for the company', (
      tester,
    ) async {
      when(
        () => storesRepository.listStores(),
      ).thenAnswer((_) async => [_store('a', 'Paris'), _store('b', 'Paris')]);
      await pump(tester, data: _route(), isCompany: true);

      expect(wizard.state.data.pickup, isNull);
      expect(find.text('magasin'), findsNWidgets(2));

      await tester.tap(find.byKey(const Key('places-pickup-option-1')));
      await settle(tester);

      expect(storeIdOf(wizard.state.data.pickup), 'b');
      verifyChosen('pickup', 'store');
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripStoreChosen,
          properties: {'side': 'departure', 'mode': 'create'},
        ),
      ).called(1);
    });

    testWidgets('stores of another city are not proposed', (tester) async {
      when(
        () => storesRepository.listStores(),
      ).thenAnswer((_) async => [_store('a', 'Lyon')]);
      await pump(tester, data: _route(), isCompany: true);

      expect(find.text('Vos magasins'), findsNothing);
      expect(find.text('Boutique a'), findsNothing);
    });

    testWidgets('a private traveler never sees stores', (tester) async {
      when(
        () => storesRepository.listStores(),
      ).thenAnswer((_) async => [_store('a', 'Paris')]);
      await pump(tester, data: _route());

      expect(find.text('Vos magasins'), findsNothing);
      verifyNever(() => storesRepository.listStores());
    });

    testWidgets('company without stores: previous trips and search', (
      tester,
    ) async {
      await pump(tester, data: _route(), isCompany: true);

      expect(find.text('Vos magasins'), findsNothing);
      expect(wizard.state.data.pickup, _parisNew);
    });

    testWidgets('locked store side cannot change', (tester) async {
      when(
        () => storesRepository.listStores(),
      ).thenAnswer((_) async => [_store('a', 'Paris')]);
      await pump(tester, data: _route(), isCompany: true);
      final locked = wizard.state.data.pickup!;
      expect(locked, isA<StoreAddressData>());

      stores.lockFromError(
        const NetworkException('verrou', code: 'departure-store-locked'),
      );
      await settle(tester);
      await settle(tester);

      expect(find.byKey(const Key('places-pickup-locked')), findsOneWidget);
      expect(
        find.text(
          'Un colis est déjà passé par ce magasin : il ne peut plus changer.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('places-pickup-option-0')), findsNothing);
      expect(find.byKey(const Key('places-pickup-position')), findsNothing);
      expect(find.byKey(const Key('places-pickup-other')), findsNothing);

      await tester.tap(find.byKey(const Key('places-pickup-locked')));
      await settle(tester);
      expect(wizard.state.data.pickup, locked);
    });

    testWidgets('a store refused at publication comes back in orange', (
      tester,
    ) async {
      when(
        () => storesRepository.listStores(),
      ).thenAnswer((_) async => [_store('a', 'Paris')]);
      await pump(tester, data: _route(), isCompany: true);
      stores.lockFromError(
        const NetworkException('verrou', code: 'departure-store-locked'),
      );
      wizard.showServerError(TripWizardStep.pickup, {
        TripWizardField.pickupAddress,
      });
      await settle(tester);
      await settle(tester);

      expect(find.byKey(const Key('places-pickup-locked')), findsOneWidget);
      final frame = tester.widget<MissingFieldFrame>(
        find.ancestor(
          of: find.byKey(const Key('places-pickup-locked')),
          matching: find.byType(MissingFieldFrame),
        ),
      );
      expect(frame.active, isTrue);
      expect(
        frame.message,
        'Un colis est déjà passé par ce magasin : il ne peut plus changer.',
      );
    });

    testWidgets('preselect skips a locked side', (tester) async {
      await pump(tester, data: _route(), lockedStore: 'departure-store-locked');

      // Le départ figé n'est pas rempli d'office ; l'arrivée l'est.
      expect(wizard.state.data.pickup, isNull);

      await pump(
        tester,
        data: _route(),
        side: TripAddressSide.delivery,
        lockedStore: 'departure-store-locked',
      );
      expect(wizard.state.data.delivery, _dakar);
    });

    testWidgets('preselect skips a locked arrival side', (tester) async {
      await pump(
        tester,
        data: _route(),
        side: TripAddressSide.delivery,
        lockedStore: 'arrival-store-locked',
      );
      expect(wizard.state.data.delivery, isNull);

      await pump(tester, data: _route(), lockedStore: 'arrival-store-locked');
      expect(wizard.state.data.pickup, _parisNew);
    });

    testWidgets('locked arrival side shows its own message', (tester) async {
      await pump(
        tester,
        data: _route().copyWith(delivery: _dakar),
        side: TripAddressSide.delivery,
      );
      stores.lockFromError(
        const NetworkException('verrou', code: 'arrival-store-locked'),
      );
      await settle(tester);

      expect(find.byKey(const Key('places-delivery-locked')), findsOneWidget);
      expect(
        find.text(
          'Un colis est déjà arrivé à ce magasin : il ne peut plus changer.',
        ),
        findsOneWidget,
      );
    });
  });

  group('modalités', () {
    testWidgets('modalities text saved to description', (tester) async {
      await pump(tester, data: _route(), side: TripAddressSide.delivery);
      expect(
        find.textContaining(
          'Comment vous remettre le colis ?',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('facultatif', findRichText: true),
        findsOneWidget,
      );
      // Modalités du retrait à l'arrivée, pas du dépôt au départ.
      expect(
        find.text(
          'Ex. : je suis joignable au guichet 5 de 9 h à 18 h, appelez-moi à '
          "l'arrivée.",
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Les expéditeurs le lisent avant de venir récupérer leur colis.',
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('places-notes')),
        'Appelez-moi en arrivant',
      );
      await settle(tester);

      expect(wizard.state.data.description, 'Appelez-moi en arrivant');
    });

    testWidgets('existing description is shown again', (tester) async {
      await pump(
        tester,
        data: _route().copyWith(description: 'Dépôt après 18 h'),
        side: TripAddressSide.delivery,
      );

      expect(find.text('Dépôt après 18 h'), findsOneWidget);
    });
  });

  group('mise en page', () {
    testWidgets('FR and EN at 360 dp: no overflow, pills stay 44 high', (
      tester,
    ) async {
      for (final locale in [AppL10n.fr, AppL10n.en]) {
        for (final side in TripAddressSide.values) {
          await pump(tester, data: _route(), side: side, locale: locale);
          final reason = '${locale.languageCode} ${side.analytics}';
          expect(tester.takeException(), isNull, reason: reason);
          final position = find.byKey(Key('places-${side.analytics}-position'));
          expect(tester.getSize(position).height, 44, reason: reason);
          expect(
            tester
                .getSize(find.byKey(Key('places-${side.analytics}-other')))
                .height,
            44,
            reason: reason,
          );
          await tester.pumpWidget(const SizedBox());
        }
      }
    });

    testWidgets('English texts', (tester) async {
      await pump(tester, data: _route(), locale: AppL10n.en);

      expect(find.text('Where are parcels handed to you?'), findsOneWidget);
      expect(find.text('In Paris, on departure day.'), findsOneWidget);
      expect(find.text('Your addresses'), findsOneWidget);
      expect(find.text('My location'), findsOneWidget);
      expect(find.text('Other address'), findsOneWidget);
      expect(find.text('last used'), findsOneWidget);

      await pump(
        tester,
        data: _route(),
        side: TripAddressSide.delivery,
        locale: AppL10n.en,
      );
      expect(find.text('Where are parcels collected?'), findsOneWidget);
      expect(find.text('In Dakar, when you arrive.'), findsOneWidget);
      expect(
        find.textContaining(
          'How can senders hand you the parcel?',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          "E.g. I'm at counter 5 from 9 am to 6 pm, call me when you arrive.",
        ),
        findsOneWidget,
      );
      expect(
        find.text('Senders read this before coming to collect their parcel.'),
        findsOneWidget,
      );
    });

    testWidgets('narrow phone with a long store name does not overflow', (
      tester,
    ) async {
      when(() => storesRepository.listStores()).thenAnswer(
        (_) async => [
          const StoreModel(
            id: 'a',
            name: 'Magasin du grand marché central de la ville de Paris',
            addressLabel:
                '123 boulevard de la Très Longue Avenue du Commerce International, Paris',
            city: 'Paris',
            lat: 48.9,
            lng: 2.3,
          ),
        ],
      );
      await pump(tester, data: _route(), isCompany: true, width: 320);

      expect(tester.takeException(), isNull);
    });
  });

  group('clavier ouvert à 360 × 640', () {
    testWidgets('address suggestions show above the keyboard', (tester) async {
      when(() => service.search(any(), any())).thenAnswer(
        (_) async => [
          for (final name in [
            'Croix-Rousse',
            'Croix-Luizet',
            'Croix-Paquet',
            'Croix-Barret',
            'Croix-Rousse Est',
          ])
            AddressSuggestion(
              placeId: name,
              mainText: name,
              secondaryText: 'Lyon',
            ),
        ],
      );
      // Ville jamais faite : la recherche est directement sur l'écran.
      await pump(
        tester,
        data: _route(from: 'Lyon'),
        height: 640,
        keyboard: 300,
      );
      final field = find.descendant(
        of: find.byKey(const Key('places-pickup-search')),
        matching: find.byType(TextField),
      );
      await tester.tap(field);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.enterText(field, 'Croix');
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }

      final viewport = tester.getRect(find.byType(SingleChildScrollView));
      expect(viewport.bottom, lessThanOrEqualTo(640 - 300 + 0.5));
      final input = tester.getRect(field);
      expect(input.top, greaterThanOrEqualTo(viewport.top - 0.5));
      // Le champ en tête, les propositions dessous, dans la zone visible.
      for (final name in ['Croix-Rousse', 'Croix-Luizet', 'Croix-Paquet']) {
        final row = tester.getRect(find.text(name));
        expect(row.top, greaterThanOrEqualTo(viewport.top - 0.5), reason: name);
        expect(
          row.bottom,
          lessThanOrEqualTo(viewport.bottom + 0.5),
          reason: name,
        );
      }
      expect(tester.takeException(), isNull);
    });
  });
}
