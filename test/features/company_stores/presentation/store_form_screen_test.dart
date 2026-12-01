import 'dart:async';

import 'package:dio/dio.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/error/app_exception.dart';
import 'package:dony/core/services/address_autocomplete_service.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/company_stores/bloc/store_form_cubit.dart';
import 'package:dony/features/company_stores/data/models/store_hours_model.dart';
import 'package:dony/features/company_stores/data/models/store_model.dart';
import 'package:dony/features/company_stores/data/models/store_request.dart';
import 'package:dony/features/company_stores/data/repositories/company_stores_repository.dart';
import 'package:dony/features/company_stores/data/stores_unavailable_exception.dart';
import 'package:dony/features/company_stores/presentation/screens/store_form_screen.dart';
import 'package:dony/features/matching/data/models/address_data.dart';
import 'package:dony/features/matching/data/models/address_suggestion.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CompanyStoresRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockAutocomplete extends Mock implements AddressAutocompleteService {}

class _FakeStoreRequest extends Fake implements StoreRequest {}

const _cocody = AddressData(
  label: 'Rue des Jardins, Cocody, Abidjan',
  lat: 5.35,
  lng: -3.98,
  city: 'Abidjan',
  country: 'CI',
);

final _store = StoreModel(
  id: 's1',
  name: 'Abidjan, Cocody',
  addressLabel: 'Rue des Jardins, Cocody, Abidjan',
  city: 'Abidjan',
  country: 'CI',
  lat: 5.35,
  lng: -3.98,
  timezone: 'Africa/Abidjan',
  openingHours: StoreHoursModel.fromJson({
    'monday': [
      {'open': '08:00', 'close': '18:00'},
    ],
    'sunday': [
      {'open': '10:00', 'close': '13:00'},
    ],
  }),
);

void main() {
  late _MockRepository repo;
  bool? popped;
  late _MockAnalytics analytics;
  late _MockAutocomplete autocomplete;
  final fr = lookupAppLocalizations(AppL10n.fr);
  final en = lookupAppLocalizations(AppL10n.en);

  setUpAll(() => registerFallbackValue(_FakeStoreRequest()));

  setUp(() {
    popped = null;
    repo = _MockRepository();
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(() => repo.createStore(any())).thenAnswer((_) async => _store);
    when(() => repo.updateStore(any(), any())).thenAnswer((_) async => _store);
    autocomplete = _MockAutocomplete();
    getIt.registerSingleton<AddressAutocompleteService>(autocomplete);
  });

  tearDown(() async => getIt.reset());

  /// Monte le formulaire sous `/`, qui affiche ce que l'écran a rendu.
  Future<StoreFormCubit> pump(
    WidgetTester tester, {
    StoreFormCubit? cubit,
    Locale locale = AppL10n.fr,
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final form = cubit ?? StoreFormCubit(repo, analytics, defaultCountry: 'CI');
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () async => popped = await context.push<bool>('/form'),
              child: const Text('liste'),
            ),
          ),
        ),
        GoRoute(
          path: '/form',
          builder: (_, _) =>
              BlocProvider.value(value: form, child: const StoreFormScreen()),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    await tester.tap(find.text('liste'));
    await tester.pumpAndSettle();
    return form;
  }

  Finder saveButton(AppLocalizations l) =>
      find.widgetWithText(DonyButton, l.storeFormSave);

  testWidgets('store_form_marks_optional_fields', (tester) async {
    await pump(tester);

    expect(find.text(fr.storeFormNewTitle), findsOneWidget);
    expect(find.text(fr.storeFormPhoneLabel), findsOneWidget);
    expect(fr.storeFormPhoneLabel, contains('(facultatif)'));
    expect(find.text(fr.storeFormPhoneHelp), findsOneWidget);
    // Les champs obligatoires ne portent pas la mention.
    expect(fr.storeFormNameLabel, isNot(contains('facultatif')));
    expect(fr.storeFormAddressLabel, isNot(contains('facultatif')));
    expect(find.text(fr.storeFormNameLabel), findsOneWidget);
    expect(find.text(fr.storeFormNameHint), findsOneWidget);
    expect(fr.storeFormNameHint, contains('Magasin de Paris 18e'));
    expect(en.storeFormPhoneLabel, contains('(optional)'));
  });

  for (final (locale, l) in [(AppL10n.fr, fr), (AppL10n.en, en)]) {
    testWidgets('form_primary_button_is_in_sticky_bottom_one_line_fr_en_360dp '
        '(${locale.languageCode})', (tester) async {
      await pump(tester, locale: locale, width: 360);

      expect(tester.takeException(), isNull);
      final button = saveButton(l);
      expect(button, findsOneWidget);
      // Collé en bas : hors de la zone qui défile.
      expect(
        find.ancestor(of: button, matching: find.byType(Scrollable)),
        findsNothing,
      );
      final fitted = find.descendant(
        of: button,
        matching: find.byWidgetPredicate(
          (w) => w is FittedBox && w.fit == BoxFit.scaleDown,
        ),
      );
      final text = find.descendant(
        of: button,
        matching: find.text(l.storeFormSave),
      );
      expect(
        tester.getSize(fitted).width / tester.getSize(text).width,
        closeTo(1, 0.001),
      );
      expect(tester.getSize(button).height, lessThan(64));

      // Les jours tiennent aussi à 360 dp, et le formulaire jour par jour.
      await tester.scrollUntilVisible(
        find.text(l.storeHoursSameEveryDay),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text(l.storeHoursSameEveryDay));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('envoi vide : chaque erreur dit quoi faire, rien n’est envoyé', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(saveButton(fr));
    await tester.pumpAndSettle();

    expect(find.text(fr.storeFormNameMissing), findsOneWidget);
    expect(find.text(fr.storeFormAddressMissing), findsOneWidget);
    verifyNever(() => repo.createStore(any()));
  });

  testWidgets('horaires impossibles : message en clair sous les horaires', (
    tester,
  ) async {
    final cubit = StoreFormCubit(repo, analytics, defaultCountry: 'CI')
      ..rangeChanged(index: 0, open: 1080, close: 480);
    await pump(tester, cubit: cubit);

    await tester.tap(saveButton(fr));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text(fr.storeHoursOpenBeforeClose),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(fr.storeHoursOpenBeforeClose), findsOneWidget);
  });

  testWidgets('jours : grosses puces de 44 px au moins, texte à 14 px', (
    tester,
  ) async {
    await pump(tester, width: 360);

    for (final day in StoreHoursModel.dayKeys) {
      final chip = find.byKey(ValueKey('store-day-$day'));
      final visible = find
          .descendant(of: chip, matching: find.byType(DecoratedBox))
          .first;
      expect(tester.getSize(visible).height, greaterThanOrEqualTo(44));
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: chip, matching: find.byType(RichText)),
      );
      expect(paragraph.text.style?.fontSize, greaterThanOrEqualTo(14));
    }
    expect(tester.takeException(), isNull);
  });

  for (final (name, error, message) in [
    (
      'hors ligne',
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.connectionError,
      ),
      (AppLocalizations l) => l.storeFormAddressOffline,
    ),
    (
      'autre échec',
      DioException(
        requestOptions: RequestOptions(),
        type: DioExceptionType.badResponse,
      ),
      (AppLocalizations l) => l.storeFormAddressResolveFailed,
    ),
  ]) {
    testWidgets('suggestion choisie mais pas placée ($name) : le dire en '
        'clair, tout de suite', (tester) async {
      when(
        () => autocomplete.search(
          any(),
          any(),
          lat: any(named: 'lat'),
          lng: any(named: 'lng'),
        ),
      ).thenAnswer(
        (_) async => const [
          AddressSuggestion(
            placeId: 'p1',
            mainText: 'Rue des Jardins',
            secondaryText: 'Cocody, Abidjan',
          ),
        ],
      );
      when(
        () => autocomplete.resolvePlace(
          any(),
          any(),
          placeName: any(named: 'placeName'),
        ),
      ).thenThrow(error);
      final cubit = await pump(tester);

      await tester.enterText(
        find.widgetWithText(TextField, fr.storeFormAddressLabel),
        'Rue des',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cocody, Abidjan'));
      await tester.pumpAndSettle();

      expect(cubit.state.lat, isNull);
      expect(find.text(message(fr)), findsOneWidget);
      expect(find.text(fr.storeFormAddressNotLocated), findsNothing);

      // Nouvelle saisie : le message réseau s'efface.
      await tester.enterText(
        find.widgetWithText(TextField, fr.storeFormAddressLabel),
        'Rue des J',
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(message(fr)), findsNothing);
    });
  }

  testWidgets('jours : toucher « Dim » ouvre le dimanche', (tester) async {
    final cubit = await pump(tester);
    expect(cubit.state.hours.openDays.contains('sunday'), isFalse);

    await tester.scrollUntilVisible(
      find.text('Dim'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Dim'));
    await tester.pumpAndSettle();
    expect(cubit.state.hours.openDays.contains('sunday'), isTrue);
  });

  testWidgets('« Ajouter d’autres horaires » : trois au plus, puis masqué', (
    tester,
  ) async {
    final cubit = await pump(tester);

    for (var i = 0; i < 2; i++) {
      await tester.scrollUntilVisible(
        find.text(fr.storeHoursAddRange),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text(fr.storeHoursAddRange));
      await tester.pumpAndSettle();
    }
    expect(cubit.state.hours.rangesFor('monday'), hasLength(3));
    expect(find.text(fr.storeHoursAddRange), findsNothing);
    expect(find.text(fr.storeHoursOpensAt), findsNWidgets(3));
  });

  testWidgets('heure de fermeture : sélecteur d’heure, minuit reste minuit', (
    tester,
  ) async {
    final cubit = StoreFormCubit(repo, analytics, defaultCountry: 'CI')
      ..rangeChanged(index: 0, close: 1440);
    await pump(tester, cubit: cubit);

    await tester.scrollUntilVisible(
      find.text(fr.storeHoursClosesAt),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('minuit'), findsOneWidget);
    await tester.tap(find.text('minuit'));
    await tester.pumpAndSettle();
    final ok = MaterialLocalizations.of(
      tester.element(find.byType(StoreFormScreen)),
    ).okButtonLabel;
    await tester.tap(find.text(ok));
    await tester.pumpAndSettle();

    // 00:00 choisi pour une fermeture : minuit de fin, pas minuit du matin.
    expect(cubit.state.hours.common.single.close, 1440);
    expect(cubit.state.hoursIssues, isEmpty);
  });

  testWidgets('jour par jour : une carte par jour ouvert', (tester) async {
    final cubit = await pump(tester);

    await tester.scrollUntilVisible(
      find.text(fr.storeHoursSameEveryDay),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(fr.storeHoursSameEveryDay));
    await tester.pumpAndSettle();
    expect(cubit.state.hours.sameEveryDay, isFalse);
    await tester.scrollUntilVisible(
      find.text('Samedi'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Lundi'), findsOneWidget);
    expect(find.text('Samedi'), findsOneWidget);
    expect(find.text('Dimanche'), findsNothing);
  });

  testWidgets('formulaire valide : envoyé, retour avec true et message', (
    tester,
  ) async {
    final cubit = await pump(tester);

    await tester.enterText(
      find.widgetWithText(TextField, fr.storeFormNameLabel),
      'Abidjan, Cocody',
    );
    cubit
      ..addressTextChanged('Rue des Jardins')
      ..addressResolved(_cocody, displayedText: 'Rue des Jardins');
    await tester.pumpAndSettle();
    expect(find.text('Abidjan'), findsWidgets);

    await tester.tap(saveButton(fr));
    await tester.pumpAndSettle();

    final sent =
        verify(() => repo.createStore(captureAny())).captured.single
            as StoreRequest;
    expect(sent.name, 'Abidjan, Cocody');
    expect(sent.city, 'Abidjan');
    expect(find.byType(StoreFormScreen), findsNothing);
    expect(popped, isTrue);
    expect(find.text(fr.storeFormSaved), findsOneWidget);
  });

  testWidgets('refus du serveur : message du catalogue, formulaire gardé', (
    tester,
  ) async {
    when(
      () => repo.createStore(any()),
    ).thenThrow(const ConflictException('limit', code: 'store-limit-reached'));
    final cubit = StoreFormCubit(repo, analytics, defaultCountry: 'CI')
      ..nameChanged('Cocody')
      ..addressTextChanged('Rue des Jardins')
      ..addressResolved(_cocody, displayedText: 'Rue des Jardins');
    await pump(tester, cubit: cubit);

    await tester.tap(saveButton(fr));
    await tester.pumpAndSettle();

    expect(find.text(fr.errorStoreLimitReachedMessage), findsOneWidget);
    expect(find.byType(StoreFormScreen), findsOneWidget);
  });

  testWidgets('modification : titre, champs repris, jour par jour', (
    tester,
  ) async {
    await pump(
      tester,
      cubit: StoreFormCubit(repo, analytics, storeId: 's1', initial: _store),
    );

    expect(find.text(fr.storeFormEditTitle), findsOneWidget);
    expect(find.text('Abidjan, Cocody'), findsOneWidget);
    expect(find.text('Rue des Jardins, Cocody, Abidjan'), findsOneWidget);
    await tester.tap(saveButton(fr));
    await tester.pumpAndSettle();
    verify(() => repo.updateStore('s1', any())).called(1);
  });

  testWidgets('fonction absente à l’envoi : retour sans erreur affichée', (
    tester,
  ) async {
    when(
      () => repo.createStore(any()),
    ).thenThrow(const StoresUnavailableException(status: 404));
    final cubit = StoreFormCubit(repo, analytics, defaultCountry: 'CI')
      ..nameChanged('Cocody')
      ..addressTextChanged('Rue des Jardins')
      ..addressResolved(_cocody, displayedText: 'Rue des Jardins');
    await pump(tester, cubit: cubit);

    await tester.tap(saveButton(fr));
    await tester.pumpAndSettle();

    expect(find.byType(StoreFormScreen), findsNothing);
    expect(popped, isFalse);
    expect(find.text(fr.commonLoadError), findsNothing);
  });

  testWidgets('relecture par lien en échec : « Réessayer » puis formulaire', (
    tester,
  ) async {
    var calls = 0;
    when(() => repo.listStores()).thenAnswer((_) async {
      calls++;
      if (calls == 1) throw const OfflineException();
      return [_store];
    });
    final cubit = StoreFormCubit(repo, analytics, storeId: 's1');
    unawaited(cubit.load());
    await pump(tester, cubit: cubit);

    expect(find.text(fr.commonLoadError), findsOneWidget);
    expect(saveButton(fr), findsNothing);
    await tester.tap(find.text(fr.commonRetry));
    await tester.pumpAndSettle();

    expect(find.text(fr.storeFormEditTitle), findsOneWidget);
    expect(find.text('Abidjan, Cocody'), findsOneWidget);
    expect(saveButton(fr), findsOneWidget);
  });

  testWidgets('magasin introuvable : message et retour possible', (
    tester,
  ) async {
    when(() => repo.listStores()).thenAnswer((_) async => []);
    final cubit = StoreFormCubit(repo, analytics, storeId: 'zz');
    unawaited(cubit.load());
    await pump(tester, cubit: cubit);

    expect(find.text(fr.storeFormNotFound), findsOneWidget);
    expect(saveButton(fr), findsNothing);
  });
}
