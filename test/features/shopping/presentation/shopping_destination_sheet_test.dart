import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/storage/hive_service.dart';
import 'package:dony/features/city/bloc/city_search_bloc.dart';
import 'package:dony/features/city/data/city_model.dart';
import 'package:dony/features/city/data/city_repository.dart';
import 'package:dony/features/city/data/recent_city_store.dart';
import 'package:dony/features/shopping/domain/shopping_destination.dart';
import 'package:dony/features/shopping/presentation/shopping_destination_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';

class _MockCities extends Mock implements CityRepository {}

class _MockHive extends Mock implements HiveService {}

class _FakeRecents extends RecentCityStore {
  _FakeRecents() : super(_MockHive());

  @override
  List<CityModel> read(CityFieldRole role) => const [];

  @override
  Future<void> add(CityFieldRole role, CityModel city) async {}
}

CityModel _city(String name, [String code = 'CI']) => CityModel(
  name: name,
  countryCode: code,
  countryName: 'Pays $code',
  lat: 0,
  lng: 0,
);

/// « Où faut-il livrer ? », la vraie feuille avec sa recherche de ville.
void main() {
  late _MockCities cities;
  ShoppingDestination? result;
  late bool closed;

  final field = find.byKey(const Key('shopping-destination-field'));
  final confirm = find.byKey(const Key('shopping-destination-confirm'));

  setUpAll(loadAppFonts);

  setUp(() async {
    cities = _MockCities();
    result = null;
    closed = false;
    await getIt.reset();
    getIt
      ..registerFactory<CitySearchBloc>(() => CitySearchBloc(cities))
      ..registerSingleton<RecentCityStore>(_FakeRecents());
  });

  tearDown(getIt.reset);

  void serve(List<CityModel> found) =>
      when(() => cities.searchCities(any())).thenAnswer((_) async => found);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> open(WidgetTester tester, {Locale locale = AppL10n.fr}) async {
    tester.view.physicalSize = const Size(360, 700) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await ShoppingDestinationSheet.show(context);
                closed = true;
              },
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await settle(tester);
  }

  testWidgets('s ouvre, cherche, et rend la ville choisie', (tester) async {
    serve([_city('Abidjan')]);
    await open(tester);
    expect(tester.takeException(), isNull);
    expect(tester.widget<DonyButton>(confirm).onPressed, isNull);

    await tester.enterText(field, 'Abid');
    await settle(tester);
    await tester.tap(find.text('Abidjan').last);
    await settle(tester);
    expect(closed, isFalse);
    await tester.tap(confirm);
    await settle(tester);
    expect(
      result,
      const ShoppingDestination(city: 'Abidjan', countryCode: 'CI'),
    );
  });

  testWidgets('« Man » tapé en allant vers « Mankono » : la feuille reste, et '
      'Man n est jamais rendu', (tester) async {
    serve([_city('Man'), _city('Mankono')]);
    await open(tester);
    await tester.enterText(field, 'Man');
    await settle(tester);
    expect(closed, isFalse);

    await tester.enterText(field, 'Manko');
    await settle(tester);
    expect(tester.widget<DonyButton>(confirm).onPressed, isNull);
    await tester.tap(find.text('Mankono').last);
    await settle(tester);
    await tester.tap(confirm);
    await settle(tester);
    expect(result?.city, 'Mankono');
  });

  testWidgets('fermée sans choisir : rien', (tester) async {
    serve(const []);
    await open(tester);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);
    expect(closed, isTrue);
    expect(result, isNull);
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp, ${locale.languageCode} : bouton sur une ligne', (
      tester,
    ) async {
      serve(const []);
      await open(tester, locale: locale);
      expectDonyButtonLabelsFit(tester, find.byType(Overlay).first);
      expect(tester.takeException(), isNull);
    });
  }
}
