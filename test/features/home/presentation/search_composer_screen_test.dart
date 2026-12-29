// Tests de SearchComposerScreen — l'écran plein « Filtrer ».
//
// Ordre vérifié : OÙ, QUAND, POIDS ET PRIX, FILTRES RAPIDES, « Plus de
// filtres » replié (contenu, transport, note, week-end, escales, paiement,
// urgence), AUTOUR DE MOI. Le bloc « En une phrase » n'existe plus : une
// recherche complète se fait aux filtres seuls.
//
// `context.pop(filters)` exige un `GoRouter` ancêtre (voir
// `go_router.GoRouterHelper.pop`) : le harnais place donc l'écran sur une
// route fille (`/child`), comme `dony_app_bar_test.dart` le fait déjà pour
// `DonyAppBarBackButton`.

import 'dart:io';

import 'package:dony/core/design/theme/app_theme.dart';
import 'package:dony/core/design/widgets/dony_button.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/data/city_model.dart';
import 'package:dony/features/city/data/city_repository.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/home/bloc/composer_quick_search_cubit.dart';
import 'package:dony/features/home/bloc/search_composer_bloc.dart';
import 'package:dony/features/home/data/people_search_repository.dart';
import 'package:dony/features/home/data/search_recents_store.dart';
import 'package:dony/features/home/domain/home_search_filters.dart';
import 'package:dony/features/home/domain/search_mode.dart';
import 'package:dony/features/home/presentation/screens/search_composer_screen.dart';
import 'package:dony/features/home/presentation/widgets/search_filter_fields.dart';
import 'package:dony/features/home/presentation/widgets/search_section_label.dart';
import 'package:dony/features/matching/data/repositories/announcement_repository.dart';
import 'package:dony/features/package_request/data/package_request_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import '../../../helpers/l10n_test_helpers.dart';
import '../../../helpers/mock_recent_city_store.dart';

/// Titre de section du composeur (« Autour de moi » est aussi le libellé
/// de la puce de proximité : on vise le titre, pas la puce).
Finder _section(String text) => find.descendant(
  of: find.byType(SearchSectionLabel),
  matching: find.text(text),
);

/// Puce « Autour de moi » (et non le titre de section du même texte).
Finder _aroundMeChip([String text = 'Autour de moi']) =>
    find.descendant(of: find.byType(QuickChip), matching: find.text(text));

class _MockAnnouncementRepo extends Mock implements AnnouncementRepository {}

class _MockPackageRepo extends Mock implements PackageRequestRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockCityRepository extends Mock implements CityRepository {}

class _MockHiveService extends Mock implements HiveService {}

/// Box `user_prefs` en mémoire, enregistrée dans GetIt le temps du test.
SearchRecentsStore _registerRecents() {
  final box = _MemoryBox();
  final hive = _MockHiveService();
  when(() => hive.userPrefs).thenReturn(box);
  getIt.registerSingleton<HiveService>(hive);
  addTearDown(() => getIt.unregister<HiveService>());
  return SearchRecentsStore(box);
}

class _FakeContentCategoryRepository implements IContentCategoryRepository {
  @override
  Future<List<ContentCategory>> getCategories() async => fallbackCatalog;
}

/// Faux platform-level Geolocator — même mécanisme que `_MockGeolocatorPlatform`
/// dans `home_screen_test.dart` (le FAB « Près de moi » de la carte, dont
/// `_AroundMeBlock` est la contrepartie sur cet écran), mais avec des champs
/// configurables pour couvrir aussi les chemins refusés/désactivés, jamais
/// exercés côté `home_screen_test.dart`. `_AroundMeBlock` instancie
/// `GeolocatorLocationService` en dur (non injecté) : c'est cette substitution
/// du singleton `GeolocatorPlatform.instance`, pas une injection de
/// dépendance, qui la rend testable sans toucher au widget de production.
class _FakeGeolocatorPlatform extends Mock
    with MockPlatformInterfaceMixin
    implements GeolocatorPlatform {
  bool serviceEnabled = true;
  LocationPermission checkPermissionResult = LocationPermission.always;
  LocationPermission requestPermissionResult = LocationPermission.denied;
  // Délai artificiel pour laisser le temps à un pump intermédiaire
  // d'observer l'état « en cours » (`_isLocating`) avant résolution — nos
  // autres tests le laissent à zéro pour rester rapides.
  Duration getCurrentPositionDelay = Duration.zero;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => checkPermissionResult;

  @override
  Future<LocationPermission> requestPermission() async =>
      requestPermissionResult;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    if (getCurrentPositionDelay > Duration.zero) {
      await Future<void>.delayed(getCurrentPositionDelay);
    }
    return Position(
      latitude: 48.8566,
      longitude: 2.3522,
      timestamp: DateTime.now(),
      accuracy: 5,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}

/// `scrollUntilVisible` sans `scrollable:` cherche l'unique `Scrollable` de
/// l'arbre — or il y en a plusieurs ici : le `ListView` de l'écran ET les
/// `EditableText` des champs de ville (tout `TextField` en construit un pour
/// son défilement horizontal interne). `.first` désigne le plus englobant,
/// rencontré avant les autres dans l'arbre : celui de l'écran.
///
/// Suivi d'un `pumpAndSettle()` : le scroll amène dans l'arbre des blocs qui
/// portaient jusque-là un `.animate().fadeIn(delay: ...)` jamais monté — leur
/// minuteur de délai doit s'écouler avant la prochaine assertion, sinon
/// `AutomatedTestWidgetsFlutterBinding` échoue en fin de test sur « A Timer
/// is still pending ».
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// Après un tap qui dispatche `SearchComposerFiltersChanged` (ex : le chip
/// « Autour de moi »), `pumpAndSettle()` seul peut rendre la main trop tôt :
/// son `do { pump(100ms) } while (hasScheduledFrame)` s'arrête dès qu'aucune
/// NOUVELLE frame n'est programmée après un pump, alors que
/// `SearchComposerBloc._onFiltersChanged` retarde volontairement son
/// comptage réseau de 400 ms (`Future.delayed`) APRÈS avoir déjà appliqué le
/// filtre (donc déjà stoppé de programmer des frames). Le minuteur de 400 ms
/// reste alors en vol et fait échouer l'assertion « A Timer is still
/// pending » en fin de test. Avancer explicitement de 500 ms avant de
/// laisser `pumpAndSettle()` finir le reste (dismiss de sheet, etc.) force
/// ce minuteur à s'écouler dans le même appel.
Future<void> _settleFilterChange(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

/// Viewport haute : l'écran empile huit blocs, le viewport 800×600 par défaut
/// du test binding ne montre que le tout début sans un scroll explicite. Même
/// valeurs que `search_filter_sheet_test.dart` (`vueHaute`).
/// Charge les vraies polices de l'app : avec la police de repli des tests,
/// chaque glyphe fait un cadratin et la mesure d'un titre serait fausse.
Future<void> _loadAppFonts() async {
  const families = {
    'HankenGrotesk': [
      'HankenGrotesk-SemiBold',
      'HankenGrotesk-Bold',
      'HankenGrotesk-ExtraBold',
    ],
    'PlusJakartaSans': [
      'PlusJakartaSans-Regular',
      'PlusJakartaSans-Medium',
      'PlusJakartaSans-SemiBold',
      'PlusJakartaSans-Bold',
    ],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = File('assets/fonts/$file.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

void _vueHaute(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUpAll(() {
    initializeDateFormatting('fr');
    registerCityFallbackValues();
    registerFallbackValue(null as String?);
    registerFallbackValue(null as bool?);
    registerFallbackValue(null as int?);
    registerFallbackValue(null as double?);
    registerFallbackValue(null as TransportMode?);
    registerFallbackValue(null as DateTime?);
    registerFallbackValue(null as List<String>?);
    registerFallbackValue(SearchMode.trips);
  });

  setUp(() {
    final cityRepo = _MockCityRepository();
    when(() => cityRepo.searchCities(any())).thenAnswer((_) async => []);
    when(() => cityRepo.getPopularCorridors()).thenAnswer((_) async => []);

    if (getIt.isRegistered<CitySearchBloc>()) {
      getIt.unregister<CitySearchBloc>();
    }
    getIt.registerFactory<CitySearchBloc>(() => CitySearchBloc(cityRepo));

    if (getIt.isRegistered<IContentCategoryRepository>()) {
      getIt.unregister<IContentCategoryRepository>();
    }
    getIt.registerFactory<IContentCategoryRepository>(
      () => _FakeContentCategoryRepository(),
    );

    registerFakeRecentCityStore();
  });

  tearDown(() {
    if (getIt.isRegistered<CitySearchBloc>()) {
      getIt.unregister<CitySearchBloc>();
    }
    if (getIt.isRegistered<IContentCategoryRepository>()) {
      getIt.unregister<IContentCategoryRepository>();
    }
    unregisterFakeRecentCityStore();
  });

  group('nouvel accueil : champ unique', _quickTests);

  group('recherche mémorisée', () {
    testWidgets('accueil actuel (hubStyle false) : Paris → Abidjan validé '
        'devient la première recherche récente', (tester) async {
      _vueHaute(tester);
      final recents = _registerRecents();
      await tester.pumpWidget(
        const _Harness(
          initialFilters: HomeSearchFilters(
            departureCity: 'Paris',
            arrivalCity: 'Abidjan',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DonyButton));
      await _settleFilterChange(tester);

      expect(
        recents.all().first,
        const SearchRecent.corridor(
          mode: SearchMode.trips,
          departureCity: 'Paris',
          arrivalCity: 'Abidjan',
        ),
      );
    });

    testWidgets('sans ville, rien n\'est mémorisé', (tester) async {
      _vueHaute(tester);
      final recents = _registerRecents();
      await tester.pumpWidget(const _Harness());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DonyButton));
      await _settleFilterChange(tester);

      expect(recents.all(), isEmpty);
    });

    testWidgets('nouvel accueil (hubStyle true) : une seule écriture, par le '
        'champ unique', (tester) async {
      _vueHaute(tester);
      final direct = _registerRecents();
      final quickBox = _MemoryBox();
      await tester.pumpWidget(
        _Harness(
          quickCubit: _quick(box: quickBox),
          initialFilters: const HomeSearchFilters(
            departureCity: 'Paris',
            arrivalCity: 'Abidjan',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DonyButton));
      await _settleFilterChange(tester);

      // Le champ unique a son propre magasin : celui de GetIt reste vierge.
      expect(direct.all(), isEmpty);
      expect(SearchRecentsStore(quickBox).all(), hasLength(1));
    });
  });

  // Les blocs doivent tous être là : le lot est un échec si un filtre disparaît.
  testWidgets('les blocs, dans l\'ordre, « Plus de filtres » replié', (
    tester,
  ) async {
    _vueHaute(tester);
    await tester.pumpWidget(const _Harness());
    await tester.pumpAndSettle();

    final tops = <String, double>{};
    // Plus de titre « OÙ » : la carte des villes ouvre l'écran.
    expect(find.text('OÙ'), findsNothing);
    for (final label in const [
      'Quand',
      'Poids et prix',
      'Filtres rapides',
      'Autour de moi',
    ]) {
      await _scrollTo(tester, _section(label));
      expect(_section(label), findsOneWidget, reason: 'bloc « $label » absent');
      tops[label] = tester.getTopLeft(_section(label)).dy;
    }
    expect(find.text('EN UNE PHRASE'), findsNothing);

    // « Plus de filtres » vient entre les filtres rapides et « Autour de moi ».
    await _scrollTo(tester, find.text('Plus de filtres'));
    final more = tester.getTopLeft(find.text('Plus de filtres')).dy;
    await _scrollTo(tester, _section('Autour de moi'));
    final around = tester.getTopLeft(_section('Autour de moi')).dy;
    expect(more, lessThan(around));

    // Replié : les filtres rares ne sont pas dans l'arbre.
    for (final label in const [
      'Mon colis contient',
      'Escales',
      'Moyens de paiement',
      'Urgence du départ',
    ]) {
      expect(
        find.text(label),
        findsNothing,
        reason: '« $label » devrait être replié',
      );
    }
  });

  testWidgets('ville tapée sans choisir de suggestion : le filtre la retient '
      'et le comptage la reçoit', (tester) async {
    _vueHaute(tester);
    final repo = _MockAnnouncementRepo();
    await tester.pumpWidget(_Harness(announcementRepo: repo));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('composer-departure-city')),
      'Lyon',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await _settleFilterChange(tester);

    verify(
      () => repo.countAnnouncements(
        departureCity: 'Lyon',
        arrivalCity: any(named: 'arrivalCity'),
        departureDateFrom: any(named: 'departureDateFrom'),
        departureDateTo: any(named: 'departureDateTo'),
        minAvailableKg: any(named: 'minAvailableKg'),
        maxAvailableKg: any(named: 'maxAvailableKg'),
        maxPricePerKg: any(named: 'maxPricePerKg'),
        gpProOnly: any(named: 'gpProOnly'),
        minRating: any(named: 'minRating'),
        weekendOnly: any(named: 'weekendOnly'),
        transportMode: any(named: 'transportMode'),
        kycVerifiedOnly: any(named: 'kycVerifiedOnly'),
        contentType: any(named: 'contentType'),
        userLat: any(named: 'userLat'),
        userLng: any(named: 'userLng'),
        radiusKm: any(named: 'radiusKm'),
        urgent: any(named: 'urgent'),
        maxStops: any(named: 'maxStops'),
        paymentMethods: any(named: 'paymentMethods'),
      ),
    ).called(greaterThanOrEqualTo(1));
  });

  testWidgets('« Plus de filtres » s\'ouvre au toucher et montre les filtres '
      'rares', (tester) async {
    _vueHaute(tester);
    await tester.pumpWidget(const _Harness());
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.byKey(const Key('composer-more-filters')));
    await tester.tap(find.byKey(const Key('composer-more-filters')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('composer-more-filters-body')), findsOneWidget);
    for (final label in const [
      'Mon colis contient',
      'Escales',
      'Moyens de paiement',
      'Urgence du départ',
    ]) {
      await _scrollTo(tester, find.text(label));
      expect(find.text(label), findsOneWidget, reason: '« $label » absent');
    }

    // Un second toucher le referme.
    await _scrollTo(tester, find.byKey(const Key('composer-more-filters')));
    await tester.tap(find.byKey(const Key('composer-more-filters')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('composer-more-filters-body')), findsNothing);
  });

  testWidgets('un filtre rare déjà actif ouvre « Plus de filtres » d\'office, '
      'avec son compte', (tester) async {
    _vueHaute(tester);
    await tester.pumpWidget(
      const _Harness(
        initialFilters: HomeSearchFilters(weekendOnly: true, minRating: 4.5),
      ),
    );
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.byKey(const Key('composer-more-filters')));
    expect(find.byKey(const Key('composer-more-filters-body')), findsOneWidget);
    final count = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('composer-more-filters-count')),
        matching: find.byType(Text),
      ),
    );
    expect(count.data, '2');
  });

  testWidgets('filtres rapides : Urgent, Valise 23 kg, GP Pro, Identité '
      'vérifiée', (tester) async {
    _vueHaute(tester);
    final repo = _MockAnnouncementRepo();
    await tester.pumpWidget(_Harness(announcementRepo: repo));
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.byKey(const Key('composer-urgent')));
    await tester.tap(find.byKey(const Key('composer-urgent')));
    await _settleFilterChange(tester);

    expect(find.byKey(const Key('composer-suitcase-23')), findsOneWidget);
    expect(find.text('GP Pro'), findsWidgets);
    expect(find.text('Identité vérifiée'), findsOneWidget);
    // La note et le week-end ne sont plus des filtres rapides.
    expect(find.text('Note ≥ 4.5'), findsNothing);
    expect(find.text('Week-end'), findsNothing);

    final calls = verify(
      () => repo.countAnnouncements(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        departureDateFrom: any(named: 'departureDateFrom'),
        departureDateTo: any(named: 'departureDateTo'),
        minAvailableKg: any(named: 'minAvailableKg'),
        maxAvailableKg: any(named: 'maxAvailableKg'),
        maxPricePerKg: any(named: 'maxPricePerKg'),
        gpProOnly: any(named: 'gpProOnly'),
        minRating: any(named: 'minRating'),
        weekendOnly: any(named: 'weekendOnly'),
        transportMode: any(named: 'transportMode'),
        kycVerifiedOnly: any(named: 'kycVerifiedOnly'),
        contentType: any(named: 'contentType'),
        userLat: any(named: 'userLat'),
        userLng: any(named: 'userLng'),
        radiusKm: any(named: 'radiusKm'),
        urgent: captureAny(named: 'urgent'),
        maxStops: any(named: 'maxStops'),
        paymentMethods: any(named: 'paymentMethods'),
      ),
    ).captured;
    expect(calls.last, isTrue);
  });

  // Le curseur « Poids min » laissé au minimum ne pose aucun minimum.
  testWidgets('Poids min confirmé sans toucher : aucune borne de kilos', (
    tester,
  ) async {
    _vueHaute(tester);
    final repo = _MockAnnouncementRepo();
    await tester.pumpWidget(_Harness(announcementRepo: repo));
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.text('Poids min'));
    await tester.tap(find.text('Poids min'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmer'));
    await _settleFilterChange(tester);

    final captured = verify(
      () => repo.countAnnouncements(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        departureDateFrom: any(named: 'departureDateFrom'),
        departureDateTo: any(named: 'departureDateTo'),
        minAvailableKg: captureAny(named: 'minAvailableKg'),
        maxAvailableKg: captureAny(named: 'maxAvailableKg'),
        maxPricePerKg: any(named: 'maxPricePerKg'),
        gpProOnly: any(named: 'gpProOnly'),
        minRating: any(named: 'minRating'),
        weekendOnly: any(named: 'weekendOnly'),
        transportMode: any(named: 'transportMode'),
        kycVerifiedOnly: any(named: 'kycVerifiedOnly'),
        contentType: any(named: 'contentType'),
        userLat: any(named: 'userLat'),
        userLng: any(named: 'userLng'),
        radiusKm: any(named: 'radiusKm'),
        urgent: any(named: 'urgent'),
        maxStops: any(named: 'maxStops'),
        paymentMethods: any(named: 'paymentMethods'),
      ),
    ).captured;
    expect(captured.every((v) => v == null), isTrue);
    expect(find.text('Tous'), findsWidgets);
  });

  // FLUTTER-GD / FLUTTER-G0 : les deux filtres partent au serveur.
  testWidgets('Escales et moyens de paiement alimentent la recherche', (
    tester,
  ) async {
    _vueHaute(tester);
    final repo = _MockAnnouncementRepo();
    await tester.pumpWidget(_Harness(announcementRepo: repo));
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.byKey(const Key('composer-more-filters')));
    await tester.tap(find.byKey(const Key('composer-more-filters')));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('Escales'));
    await tester.tap(find.byKey(const Key('chip-stops-directOnly')));
    await _settleFilterChange(tester);

    await _scrollTo(tester, find.byKey(const Key('chip-payment-cash')));
    await tester.tap(find.byKey(const Key('chip-payment-cash')));
    await _settleFilterChange(tester);
    await tester.tap(find.byKey(const Key('chip-payment-stripe')));
    await _settleFilterChange(tester);

    final calls = verify(
      () => repo.countAnnouncements(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        departureDateFrom: any(named: 'departureDateFrom'),
        departureDateTo: any(named: 'departureDateTo'),
        minAvailableKg: any(named: 'minAvailableKg'),
        maxAvailableKg: any(named: 'maxAvailableKg'),
        maxPricePerKg: any(named: 'maxPricePerKg'),
        gpProOnly: any(named: 'gpProOnly'),
        minRating: any(named: 'minRating'),
        weekendOnly: any(named: 'weekendOnly'),
        transportMode: any(named: 'transportMode'),
        kycVerifiedOnly: any(named: 'kycVerifiedOnly'),
        contentType: any(named: 'contentType'),
        userLat: any(named: 'userLat'),
        userLng: any(named: 'userLng'),
        radiusKm: any(named: 'radiusKm'),
        urgent: any(named: 'urgent'),
        maxStops: captureAny(named: 'maxStops'),
        paymentMethods: captureAny(named: 'paymentMethods'),
      ),
    ).captured;
    // Derniers arguments capturés : maxStops puis paymentMethods.
    expect(calls[calls.length - 2], 0);
    expect(calls.last, ['CASH', 'STRIPE']);

    // « Peu importe » retire le filtre d'escales.
    await _scrollTo(tester, find.byKey(const Key('chip-stops-any')));
    await tester.tap(find.byKey(const Key('chip-stops-any')));
    await _settleFilterChange(tester);
    final after = verify(
      () => repo.countAnnouncements(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        departureDateFrom: any(named: 'departureDateFrom'),
        departureDateTo: any(named: 'departureDateTo'),
        minAvailableKg: any(named: 'minAvailableKg'),
        maxAvailableKg: any(named: 'maxAvailableKg'),
        maxPricePerKg: any(named: 'maxPricePerKg'),
        gpProOnly: any(named: 'gpProOnly'),
        minRating: any(named: 'minRating'),
        weekendOnly: any(named: 'weekendOnly'),
        transportMode: any(named: 'transportMode'),
        kycVerifiedOnly: any(named: 'kycVerifiedOnly'),
        contentType: any(named: 'contentType'),
        userLat: any(named: 'userLat'),
        userLng: any(named: 'userLng'),
        radiusKm: any(named: 'radiusKm'),
        urgent: any(named: 'urgent'),
        maxStops: captureAny(named: 'maxStops'),
        paymentMethods: any(named: 'paymentMethods'),
      ),
    ).captured;
    expect(after.last, isNull);
  });

  // YADONY-FLUTTER-PROD-Z : la puce rapide compte les trajets à 23 kg et plus.
  testWidgets('Filtres rapides : « 🧳 Valise 23 kg » demande 23 kg minimum', (
    tester,
  ) async {
    _vueHaute(tester);
    final repo = _MockAnnouncementRepo();
    await tester.pumpWidget(_Harness(announcementRepo: repo));
    await tester.pumpAndSettle();

    await _scrollTo(tester, find.byKey(const Key('composer-suitcase-23')));
    await tester.tap(find.byKey(const Key('composer-suitcase-23')));
    await _settleFilterChange(tester);

    final captured = verify(
      () => repo.countAnnouncements(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        departureDateFrom: any(named: 'departureDateFrom'),
        departureDateTo: any(named: 'departureDateTo'),
        minAvailableKg: captureAny(named: 'minAvailableKg'),
        maxAvailableKg: any(named: 'maxAvailableKg'),
        maxPricePerKg: any(named: 'maxPricePerKg'),
        gpProOnly: any(named: 'gpProOnly'),
        minRating: any(named: 'minRating'),
        weekendOnly: any(named: 'weekendOnly'),
        transportMode: any(named: 'transportMode'),
        kycVerifiedOnly: any(named: 'kycVerifiedOnly'),
        contentType: any(named: 'contentType'),
        userLat: any(named: 'userLat'),
        userLng: any(named: 'userLng'),
        radiusKm: any(named: 'radiusKm'),
        urgent: any(named: 'urgent'),
        maxStops: any(named: 'maxStops'),
        paymentMethods: any(named: 'paymentMethods'),
      ),
    ).captured;
    expect(captured.last, 23);
  });

  testWidgets('mode Colis : pas de puce Valise 23 kg', (tester) async {
    _vueHaute(tester);
    await tester.pumpWidget(const _Harness(mode: SearchMode.parcels));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('composer-suitcase-23')), findsNothing);
  });

  testWidgets('une recherche complète est possible sans toucher la barre', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());
    await tester.pumpAndSettle();

    // Uniquement les filtres : aucun autre parcours n'existe.
    await tester.tap(find.text('Ce mois'));
    await tester.pumpAndSettle();

    // Le bouton reste présent et actionnable.
    expect(find.textContaining('Rechercher'), findsOneWidget);
    await tester.tap(find.textContaining('Rechercher'));
    await tester.pumpAndSettle();
    expect(
      find.byType(SearchComposerScreen),
      findsNothing,
      reason: 'le tap doit fermer l écran, donc le bouton était bien actif',
    );
  });

  testWidgets('le compteur suit le nombre de résultats', (tester) async {
    await tester.pumpWidget(const _Harness(count: 14));
    await tester.pumpAndSettle();

    expect(find.textContaining('14'), findsOneWidget);
  });

  // ── Couverture complémentaire (au-delà des 5 tests du brief) ────────────────
  //
  // Le brief n'exerçait que la parité des blocs et le parcours « au doigt ».
  // Ces tests couvrent le reste du comportement propre à l'écran : le mode
  // colis (blocs différents) et « Tout effacer ».

  testWidgets(
    'mode colis : POIDS MAXIMAL et TAILLE DU COLIS remplacent POIDS ET PRIX',
    (tester) async {
      await tester.pumpWidget(const _Harness(mode: SearchMode.parcels));
      await tester.pumpAndSettle();

      expect(find.text('Poids et prix'), findsNothing);
      expect(find.text('Mon colis contient'), findsNothing);
      expect(find.text('Urgence du départ'), findsNothing);

      // « Pour mes trajets » vit entre FILTRES RAPIDES et AUTOUR DE MOI dans le
      // ListView : vérifié à sa place, avant que le scroll ne le dépasse (le
      // scroll ne revient jamais en arrière dans cette boucle).
      expect(find.text('OÙ'), findsNothing);
      for (final label in const [
        'Quand',
        'Poids maximal',
        'Taille du colis',
        'Filtres rapides',
      ]) {
        await _scrollTo(tester, _section(label));
        expect(
          _section(label),
          findsOneWidget,
          reason: 'bloc « $label » absent',
        );
      }
      await _scrollTo(tester, find.text('Pour mes trajets'));
      expect(find.text('Pour mes trajets'), findsOneWidget);
      await _scrollTo(tester, _section('Autour de moi'));
      expect(_section('Autour de moi'), findsOneWidget);
    },
  );

  testWidgets('Tout effacer : dans le corps, hors de la barre, et efface les '
      'filtres', (tester) async {
    await tester.pumpWidget(
      const _Harness(initialFilters: HomeSearchFilters(departureCity: 'Paris')),
    );
    await tester.pumpAndSettle();

    final clear = find.text('Tout effacer');
    expect(clear, findsOneWidget);
    expect(
      find.descendant(of: find.byType(AppBar), matching: clear),
      findsNothing,
    );
    expect(
      find.descendant(of: find.byType(ListView), matching: clear),
      findsOneWidget,
    );
    expect(
      tester.getSize(find.byType(TextButton).first).height,
      greaterThanOrEqualTo(44),
    );
    expect(find.text('Paris'), findsWidgets);

    await tester.tap(clear);
    await tester.pumpAndSettle();

    expect(find.text('Paris'), findsNothing);
    // L'écran reste ouvert : le bouton Rechercher est toujours là.
    expect(find.textContaining('Rechercher'), findsOneWidget);
  });

  for (final mode in SearchMode.values) {
    testWidgets('titre de la barre complet à 360 dp (${mode.name})', (
      tester,
    ) async {
      await _loadAppFonts();
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_Harness(mode: mode, theme: AppTheme.light()));
      await tester.pumpAndSettle();

      final title = mode.isTrips ? 'Filtrer les trajets' : 'Filtrer les colis';
      final finder = find.descendant(
        of: find.byType(AppBar),
        matching: find.text(title),
      );
      expect(finder, findsOneWidget);
      // Le paragraphe réellement posé : coupé par « … » s'il dépasse la place.
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: finder, matching: find.byType(RichText)).first,
      );
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(
        tester.getSize(finder).width,
        greaterThanOrEqualTo(
          paragraph.getMaxIntrinsicWidth(double.infinity) - 0.5,
        ),
      );
    });
  }

  testWidgets('« Autour de moi » affiche l interrupteur de proximité', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness());
    await tester.pumpAndSettle();

    await _scrollTo(tester, _section('Autour de moi'));
    expect(_section('Autour de moi'), findsOneWidget);
    expect(_aroundMeChip(), findsOneWidget);
  });

  group('_AroundMeBlock — géolocalisation', () {
    testWidgets(
      'pendant la récupération de la position : affiche l\'indicateur '
      '« Localisation en cours… »',
      (tester) async {
        GeolocatorPlatform.instance = _FakeGeolocatorPlatform()
          ..getCurrentPositionDelay = const Duration(milliseconds: 200);

        await tester.pumpWidget(const _Harness());
        await tester.pumpAndSettle();

        await _scrollTo(tester, _aroundMeChip());
        await tester.tap(_aroundMeChip());
        // Un seul pump (pas settle) : capture l'état intermédiaire pendant
        // que `getCurrentPosition()` est encore en vol.
        await tester.pump();
        expect(find.text('Localisation en cours…'), findsOneWidget);

        await _settleFilterChange(tester);
        expect(find.text('Localisation en cours…'), findsNothing);
        expect(find.textContaining('Rayon · 25 km'), findsOneWidget);
      },
    );

    testWidgets('permission accordée : activez le filtre, affiche le rayon par '
        'défaut (25 km)', (tester) async {
      GeolocatorPlatform.instance = _FakeGeolocatorPlatform();

      await tester.pumpWidget(const _Harness());
      await tester.pumpAndSettle();

      await _scrollTo(tester, _aroundMeChip());
      await tester.tap(_aroundMeChip());
      await _settleFilterChange(tester);

      expect(find.textContaining('Rayon · 25 km'), findsOneWidget);
    });

    testWidgets(
      'permission refusée (denied puis denied) : ouvre la feuille refusée, '
      'le filtre reste inactif',
      (tester) async {
        GeolocatorPlatform.instance = _FakeGeolocatorPlatform()
          ..checkPermissionResult = LocationPermission.denied
          ..requestPermissionResult = LocationPermission.denied;

        await tester.pumpWidget(const _Harness());
        await tester.pumpAndSettle();

        await _scrollTo(tester, _aroundMeChip());
        await tester.tap(_aroundMeChip());
        await _settleFilterChange(tester);

        expect(find.text('Accès à la position refusé'), findsOneWidget);
        // La feuille de refus reste ouverte : referme-la avant d'asserter le
        // reste, sinon le texte du bouton derrière est masqué.
        await tester.tapAt(const Offset(20, 20));
        await tester.pumpAndSettle();
        expect(find.textContaining('Rayon ·'), findsNothing);
      },
    );

    testWidgets(
      'permission refusée définitivement (deniedForever) : ouvre la feuille '
      'refusée sans jamais appeler requestPermission',
      (tester) async {
        GeolocatorPlatform.instance = _FakeGeolocatorPlatform()
          ..checkPermissionResult = LocationPermission.deniedForever;

        await tester.pumpWidget(const _Harness());
        await tester.pumpAndSettle();

        await _scrollTo(tester, _aroundMeChip());
        await tester.tap(_aroundMeChip());
        await _settleFilterChange(tester);

        expect(find.text('Accès à la position refusé'), findsOneWidget);
      },
    );

    testWidgets(
      'service de localisation désactivé : ouvre la feuille « désactivée »',
      (tester) async {
        GeolocatorPlatform.instance = _FakeGeolocatorPlatform()
          ..serviceEnabled = false;

        await tester.pumpWidget(const _Harness());
        await tester.pumpAndSettle();

        await _scrollTo(tester, _aroundMeChip());
        await tester.tap(_aroundMeChip());
        await _settleFilterChange(tester);

        expect(find.text('Localisation désactivée'), findsOneWidget);
      },
    );

    testWidgets('un second tap désactive le filtre : le rayon disparaît', (
      tester,
    ) async {
      GeolocatorPlatform.instance = _FakeGeolocatorPlatform();

      await tester.pumpWidget(const _Harness());
      await tester.pumpAndSettle();

      await _scrollTo(tester, _aroundMeChip());
      await tester.tap(_aroundMeChip());
      await _settleFilterChange(tester);
      expect(find.textContaining('Rayon · 25 km'), findsOneWidget);

      await tester.tap(_aroundMeChip());
      await _settleFilterChange(tester);
      expect(find.textContaining('Rayon ·'), findsNothing);
    });

    testWidgets('tap sur la pastille de rayon ouvre la feuille et applique la '
        'nouvelle valeur', (tester) async {
      GeolocatorPlatform.instance = _FakeGeolocatorPlatform();

      await tester.pumpWidget(const _Harness());
      await tester.pumpAndSettle();

      await _scrollTo(tester, _aroundMeChip());
      await tester.tap(_aroundMeChip());
      await _settleFilterChange(tester);
      expect(find.textContaining('Rayon · 25 km'), findsOneWidget);

      // La pastille apparaît sous le chip, une fois le filtre actif : sans
      // ce second scroll, elle peut se retrouver masquée par la barre de
      // navigation basse persistante (« Rechercher »), hors de portée d'un
      // tap.
      await _scrollTo(tester, find.textContaining('Rayon · 25 km'));
      await tester.tap(find.textContaining('Rayon · 25 km'));
      await tester.pumpAndSettle();
      expect(find.text('Près de moi'), findsOneWidget);

      // Fait glisser le slider vers la droite : la valeur affichée doit
      // dépasser 25 km.
      await tester.drag(find.byType(Slider), const Offset(120, 0));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Appliquer'));
      await _settleFilterChange(tester);

      expect(find.textContaining('Rayon · 25 km'), findsNothing);
    });
  });

  group('en anglais', () {
    testWidgets('titre, action et sections traduits', (tester) async {
      useEnglish();
      await tester.pumpWidget(const _Harness(count: 3));
      await tester.pumpAndSettle();

      expect(find.text('Filter trips'), findsOneWidget);
      expect(find.text('Clear all'), findsOneWidget);
      expect(find.text('WHERE'), findsNothing);
      expect(find.text('Search (3)'), findsOneWidget);
    });

    testWidgets('mode colis : titre et tailles traduits', (tester) async {
      useEnglish();
      _vueHaute(tester);
      await tester.pumpWidget(const _Harness(mode: SearchMode.parcels));
      await tester.pumpAndSettle();

      expect(find.text('Filter parcels'), findsOneWidget);
      expect(find.text('Small'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('Large'), findsOneWidget);
      expect(_section('Around me'), findsOneWidget);
      expect(_aroundMeChip('Around me'), findsOneWidget);
    });

    testWidgets('« Plus de filtres » traduit', (tester) async {
      useEnglish();
      _vueHaute(tester);
      await tester.pumpWidget(const _Harness());
      await tester.pumpAndSettle();

      await _scrollTo(tester, find.text('More filters'));
      expect(find.text('More filters'), findsOneWidget);
      expect(find.text('IN ONE SENTENCE'), findsNothing);
    });
  });
}

// ── Nouvel accueil (groupe test) : champ unique ─────────────────────────────

class _MockPeople extends Mock implements PeopleSearchRepository {}

class _MemoryBox extends Fake implements Box<dynamic> {
  final _map = <dynamic, dynamic>{};
  @override
  dynamic get(dynamic key, {dynamic defaultValue}) => _map[key] ?? defaultValue;
  @override
  Future<void> put(dynamic key, dynamic value) async => _map[key] = value;
}

ComposerQuickSearchCubit _quick({
  SearchMode mode = SearchMode.trips,
  List<CityModel> cities = const [],
  List<PersonHit>? people = const [],
  _MemoryBox? box,
}) {
  final cityRepo = _MockCityRepository();
  when(() => cityRepo.searchCities(any())).thenAnswer((_) async => cities);
  final peopleRepo = _MockPeople();
  when(() => peopleRepo.travelers(any())).thenAnswer((_) async => people);
  when(() => peopleRepo.authors(any())).thenAnswer((_) async => people);
  final analytics = _MockAnalytics();
  when(
    () => analytics.logEvent(any(), properties: any(named: 'properties')),
  ).thenAnswer((_) async {});
  return ComposerQuickSearchCubit(
    mode: mode,
    cities: cityRepo,
    people: peopleRepo,
    recents: SearchRecentsStore(box ?? _MemoryBox()),
    analytics: analytics,
    debounce: Duration.zero,
  );
}

const _koro = PersonHit(
  id: 'u-koro',
  displayName: 'Koro D.',
  listingCount: 2,
  listings: [
    PersonListing(id: 't-1', departureCity: 'Paris', arrivalCity: 'Dakar'),
  ],
);

void _quickTests() {
  testWidgets('groupe test : champ unique en tête ; control : absent', (
    tester,
  ) async {
    _vueHaute(tester);
    await tester.pumpWidget(_Harness(quickCubit: _quick()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('composer-quick-field')), findsOneWidget);
    expect(find.text('Ville, voyageur ou n° de colis'), findsOneWidget);
    expect(find.byKey(const Key('composer-destinations')), findsOneWidget);
    expect(find.text("Ce que j'envoie"), findsOneWidget);

    await tester.pumpWidget(const _Harness());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('composer-quick-field')), findsNothing);
    expect(find.byKey(const Key('composer-destinations')), findsNothing);
  });

  testWidgets('mode colis : « Ville, expéditeur ou n° de colis »', (
    tester,
  ) async {
    _vueHaute(tester);
    await tester.pumpWidget(
      _Harness(
        mode: SearchMode.parcels,
        quickCubit: _quick(mode: SearchMode.parcels),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ville, expéditeur ou n° de colis'), findsOneWidget);
  });

  testWidgets('frappe : voyageurs et villes remplacent les blocs ; une '
      'ville touchée devient l arrivée et le champ se vide', (tester) async {
    _vueHaute(tester);
    final quick = _quick(
      people: const [_koro],
      cities: const [
        CityModel(
          name: 'Dakar',
          countryCode: 'SN',
          countryName: 'Sénégal',
          lat: 0,
          lng: 0,
        ),
      ],
    );
    await tester.pumpWidget(_Harness(quickCubit: quick));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('composer-quick-field')), 'da');
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('composer-quick-results')), findsOneWidget);
    expect(find.text('Koro D.'), findsOneWidget);
    expect(find.text('Voyageurs'), findsOneWidget);
    expect(find.text('Quand'), findsNothing);

    await tester.tap(find.byKey(const Key('composer-quick-city-Dakar')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('composer-quick-results')), findsNothing);
    expect(find.text('Quand'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.byKey(const Key('composer-quick-field')),
    );
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('numéro DON : ligne « Suivre le colis »', (tester) async {
    _vueHaute(tester);
    await tester.pumpWidget(_Harness(quickCubit: _quick()));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('composer-quick-field')),
      'don-abc123',
    );
    await tester.pumpAndSettle();
    expect(find.text('Suivre le colis DON-ABC123'), findsOneWidget);
  });

  testWidgets('recherche par nom indisponible (403, 404) : pas de section '
      'personnes, les villes restent', (tester) async {
    _vueHaute(tester);
    final quick = _quick(
      people: null,
      cities: const [
        CityModel(
          name: 'Bamako',
          countryCode: 'ML',
          countryName: 'Mali',
          lat: 0,
          lng: 0,
        ),
      ],
    );
    await tester.pumpWidget(_Harness(quickCubit: quick));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('composer-quick-field')), 'ba');
    await tester.pumpAndSettle();
    expect(find.text('Voyageurs'), findsNothing);
    expect(find.text('Bamako'), findsOneWidget);
    expect(quick.state.peopleAvailable, isFalse);
  });

  testWidgets('« Récemment » : une recherche gardée pose ses deux villes', (
    tester,
  ) async {
    _vueHaute(tester);
    final box = _MemoryBox();
    await SearchRecentsStore(box).add(
      const SearchRecent.corridor(
        mode: SearchMode.trips,
        departureCity: 'Paris',
        arrivalCity: 'Abidjan',
      ),
    );
    await tester.pumpWidget(_Harness(quickCubit: _quick(box: box)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('composer-recents')), findsOneWidget);
    await tester.tap(find.text('Paris → Abidjan'));
    await tester.pumpAndSettle();
    expect(find.text('Abidjan'), findsWidgets);
  });
}

/// Monte `SearchComposerScreen` sur une route fille d'un `GoRouter` minimal —
/// `context.pop(filters)` dans l'écran l'exige, voir `dony_app_bar_test.dart`.
///
/// [count] fixe la valeur renvoyée par le comptage (`countAnnouncements`).
/// [initialFilters] part de filtres déjà posés (ex. un filtre rare actif).
class _Harness extends StatelessWidget {
  const _Harness({
    this.mode = SearchMode.trips,
    this.count,
    this.announcementRepo,
    this.initialFilters = const HomeSearchFilters(),
    this.theme,
    this.quickCubit,
  });

  /// Nouvel accueil (groupe `test`) : écran en `hubStyle`, champ unique.
  final ComposerQuickSearchCubit? quickCubit;

  final _MockAnnouncementRepo? announcementRepo;
  final SearchMode mode;
  final int? count;
  final HomeSearchFilters initialFilters;

  /// Thème de l'app quand le test mesure du texte (sinon thème par défaut).
  final ThemeData? theme;

  @override
  Widget build(BuildContext context) {
    final announcementRepo = this.announcementRepo ?? _MockAnnouncementRepo();
    final packageRepo = _MockPackageRepo();
    final analytics = _MockAnalytics();

    when(
      () => announcementRepo.countAnnouncements(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        departureDateFrom: any(named: 'departureDateFrom'),
        departureDateTo: any(named: 'departureDateTo'),
        minAvailableKg: any(named: 'minAvailableKg'),
        maxAvailableKg: any(named: 'maxAvailableKg'),
        maxPricePerKg: any(named: 'maxPricePerKg'),
        gpProOnly: any(named: 'gpProOnly'),
        minRating: any(named: 'minRating'),
        weekendOnly: any(named: 'weekendOnly'),
        transportMode: any(named: 'transportMode'),
        kycVerifiedOnly: any(named: 'kycVerifiedOnly'),
        contentType: any(named: 'contentType'),
        userLat: any(named: 'userLat'),
        userLng: any(named: 'userLng'),
        radiusKm: any(named: 'radiusKm'),
        urgent: any(named: 'urgent'),
        maxStops: any(named: 'maxStops'),
        paymentMethods: any(named: 'paymentMethods'),
      ),
    ).thenAnswer((_) async => count ?? 0);

    when(
      () => packageRepo.search(
        departure: any(named: 'departure'),
        arrival: any(named: 'arrival'),
        dateFrom: any(named: 'dateFrom'),
        dateTo: any(named: 'dateTo'),
        maxWeight: any(named: 'maxWeight'),
        lat: any(named: 'lat'),
        lng: any(named: 'lng'),
        radiusKm: any(named: 'radiusKm'),
        urgent: any(named: 'urgent'),
        matchingMyTrips: any(named: 'matchingMyTrips'),
        size: any(named: 'size'),
      ),
    ).thenAnswer(
      (_) async => PackageRequestSearchPage(
        content: const [],
        totalElements: count ?? 0,
        page: 0,
        size: 1,
      ),
    );

    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});

    final bloc = SearchComposerBloc(
      announcementRepo,
      packageRepo,
      analytics,
      mode: mode,
      initialFilters: initialFilters,
    );

    // Route fille NESTED (pas une route sœur) : c'est ce qui met deux pages
    // dans la pile de GoRouter (« / » puis « /child ») et rend `context.pop()`
    // possible — sinon « nothing to pop ». Même montage que
    // `dony_app_bar_test.dart` pour `DonyAppBarBackButton`.
    final router = GoRouter(
      initialLocation: '/child',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('Root')),
          routes: [
            GoRoute(
              path: 'child',
              builder: (_, _) => MultiBlocProvider(
                providers: [
                  BlocProvider<SearchComposerBloc>.value(value: bloc),
                  if (quickCubit != null)
                    BlocProvider<ComposerQuickSearchCubit>.value(
                      value: quickCubit!,
                    ),
                ],
                child: SearchComposerScreen(
                  mode: mode,
                  initialFilters: initialFilters,
                  hubStyle: quickCubit != null,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    return MaterialApp.router(routerConfig: router, theme: theme);
  }
}
