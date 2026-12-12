import 'dart:async';

import 'package:dony/core/currency/currency_formatter.dart';
import 'package:dony/core/currency/supported_currency.dart';
import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/trip_price_suggestion_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_grid_cubit.dart';
import 'package:dony/features/matching/data/models/trip_price_suggestion.dart';
import 'package:dony/features/matching/data/repositories/price_suggestion_repository.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/capacity_step.dart';
import 'package:dony/features/price_grid/data/models/price_grid_item_model.dart';
import 'package:dony/features/price_grid/data/models/price_grid_suggestion.dart';
import 'package:dony/features/price_grid/data/repositories/price_grid_repository.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../widgets/trip_owner/trip_card_harness.dart' show loadAppFonts;

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockSuggestions extends Mock implements PriceSuggestionRepository {}

class _MockGrid extends Mock implements PriceGridRepository {}

const _phone = PriceGridItemModel(
  id: 'p1',
  label: 'Téléphone',
  unitPriceNet: 30,
  unitPriceDisplay: 33,
  position: 0,
);

TripWizardData _route({String? from = 'FR', String? to = 'SN'}) =>
    TripWizardData(
      departureCity: 'Paris',
      departureCountryCode: from,
      arrivalCity: 'Dakar',
      arrivalCountryCode: to,
    );

TripPriceSuggestion _suggestion({
  String currency = 'EUR',
  double? pricePerKg = 8,
  List<TripPriceSuggestionItem> items = const [
    TripPriceSuggestionItem(label: 'Ordinateur', unitPrice: 40),
  ],
}) => TripPriceSuggestion(
  currency: currency,
  pricePerKg: pricePerKg,
  sampleSize: 12,
  items: items,
);

void main() {
  late _MockAnalytics analytics;
  late _MockSuggestions suggestions;
  late _MockGrid gridRepository;

  late TripWizardCubit wizard;
  late TripPriceSuggestionCubit price;
  late TripWizardGridCubit grid;

  setUpAll(() async {
    await loadAppFonts();
  });

  setUp(() {
    analytics = _MockAnalytics();
    suggestions = _MockSuggestions();
    gridRepository = _MockGrid();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    when(
      () => suggestions.getSuggestions(
        departureCity: any(named: 'departureCity'),
        arrivalCity: any(named: 'arrivalCity'),
        currency: any(named: 'currency'),
      ),
    ).thenAnswer((_) async => _suggestion());
    when(() => gridRepository.getItems()).thenAnswer((_) async => const []);
  });

  Future<void> settle(WidgetTester tester) =>
      tester.pump(const Duration(milliseconds: 400));

  /// Écran de la capacité pour [step] : kilos, prix au kilo ou prix par
  /// article.
  Widget stepWidget(TripWizardStep step, {OpenPriceGrid? openPriceGrid}) =>
      switch (step) {
        TripWizardStep.kilos => const KilosStep(),
        TripWizardStep.price => const PriceStep(),
        _ => ItemPricesStep(openPriceGrid: openPriceGrid),
      };

  Future<void> pump(
    WidgetTester tester, {
    TripWizardStep step = TripWizardStep.price,
    TripWizardData? data,
    bool isCompany = false,
    bool isGpPro = false,
    bool withCubits = true,
    Locale locale = AppL10n.fr,
    double width = 360,
    double textScale = 1,
    OpenPriceGrid? openPriceGrid,
    bool dark = false,
  }) async {
    tester.view.physicalSize = Size(width * 3, 3200 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    wizard = TripWizardCubit(analytics, isCompany: isCompany, isGpPro: isGpPro)
      ..update((_) => data ?? _route())
      ..goTo(step);
    price = TripPriceSuggestionCubit(suggestions, analytics);
    grid = TripWizardGridCubit(gridRepository);
    // Comme l'écran du parcours : la grille est lue avant ces écrans.
    if (withCubits) await grid.load();
    addTearDown(wizard.close);
    addTearDown(price.close);
    addTearDown(grid.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: wizard),
              if (withCubits) ...[
                BlocProvider.value(value: price),
                BlocProvider.value(value: grid),
              ],
            ],
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: KeyedSubtree(
                key: UniqueKey(),
                child: stepWidget(step, openPriceGrid: openPriceGrid),
              ),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    await settle(tester);
    await settle(tester);
  }

  String money(num amount, [SupportedCurrency c = SupportedCurrency.eur]) =>
      CurrencyFormatter.formatOrPlain(amount, c, compact: true);

  String kgShown(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('capacity-kg-value'))).data!;

  String priceShown(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('capacity-price-value'))).data!;

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await settle(tester);
  }

  /// Échelle à laquelle un texte est réellement peint : 1 s'il est à sa
  /// taille normale, moins si le `FittedBox` de [DonyButton] l'a rétréci.
  double paintedScale(WidgetTester tester, Finder text) =>
      tester.getRect(text).width / tester.getSize(text).width;

  group('kilos', () {
    testWidgets('kg stepper +/- 1 and shortcuts 5 10 23 32 46', (tester) async {
      await pump(tester, step: TripWizardStep.kilos);

      expect(kgShown(tester), '23');
      expect(find.text('Combien de kilos emportez-vous ?'), findsOneWidget);
      expect(find.text('Kilos disponibles'), findsOneWidget);
      // Seulement les kilos : le prix et les articles ont leurs écrans.
      expect(find.byKey(const Key('capacity-price-card')), findsNothing);
      expect(find.byKey(const Key('capacity-items-card')), findsNothing);
      expect(find.byKey(const Key('negotiable-toggle')), findsNothing);

      await tapKey(tester, 'capacity-kg-increase');
      expect(wizard.state.data.availableKg, 24);
      expect(kgShown(tester), '24');

      await tapKey(tester, 'capacity-kg-decrease');
      await tapKey(tester, 'capacity-kg-decrease');
      expect(wizard.state.data.availableKg, 22);

      for (final kg in [5, 10, 23, 32, 46]) {
        expect(find.text('$kg kg'), findsOneWidget);
        await tapKey(tester, 'capacity-kg-shortcut-$kg');
        expect(wizard.state.data.availableKg, kg.toDouble());
        expect(kgShown(tester), '$kg');
      }
    });

    testWidgets('selected shortcut uses inverseSurface', (tester) async {
      await pump(tester, step: TripWizardStep.kilos);

      Color? fill(int kg) => tester
          .widget<Material>(find.byKey(Key('capacity-kg-shortcut-$kg')))
          .color;
      final cs = Theme.of(
        tester.element(find.byKey(const Key('capacity-kg-card'))),
      ).colorScheme;

      expect(fill(23), cs.inverseSurface);
      expect(fill(10), isNot(cs.inverseSurface));

      await tapKey(tester, 'capacity-kg-shortcut-10');
      expect(fill(10), cs.inverseSurface);
      expect(fill(23), isNot(cs.inverseSurface));
    });

    testWidgets('kg 0 blocks next and says so', (tester) async {
      await pump(tester, step: TripWizardStep.kilos);
      await tapKey(tester, 'capacity-kg-shortcut-5');
      for (var i = 0; i < 5; i++) {
        await tapKey(tester, 'capacity-kg-decrease');
      }
      expect(wizard.state.data.availableKg, 0);

      final moved = wizard.next(cardUsable: false, mobileMoneyUsable: false);
      await settle(tester);

      expect(moved, isFalse);
      expect(wizard.state.step, TripWizardStep.kilos);
      expect(wizard.state.highlighted, {TripWizardField.availableKg});
      expect(
        find.text('Indiquez combien de kilos vous emportez'),
        findsOneWidget,
      );

      // Un kilo suffit : l'écran du prix suit.
      await tapKey(tester, 'capacity-kg-increase');
      expect(
        find.text('Indiquez combien de kilos vous emportez'),
        findsNothing,
      );
      expect(wizard.next(cardUsable: false, mobileMoneyUsable: false), isTrue);
      expect(wizard.state.step, TripWizardStep.price);
    });

    testWidgets('the minus button stops at 0', (tester) async {
      await pump(
        tester,
        step: TripWizardStep.kilos,
        data: _route().copyWith(availableKg: 0),
      );

      await tester.tap(find.byKey(const Key('capacity-kg-decrease')));
      await settle(tester);

      expect(wizard.state.data.availableKg, 0);
    });

    testWidgets('the plus button stops at the ceiling', (tester) async {
      await pump(
        tester,
        step: TripWizardStep.kilos,
        data: _route().copyWith(availableKg: kCapacityMaxKg),
      );

      await tester.tap(find.byKey(const Key('capacity-kg-increase')));
      await settle(tester);

      expect(wizard.state.data.availableKg, kCapacityMaxKg);
    });
  });

  group('prix au kilo', () {
    testWidgets('price prefilled with route suggestion and clamped', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('À quel prix le kilo ?'), findsOneWidget);
      expect(find.byKey(const Key('capacity-kg-card')), findsNothing);
      expect(find.byKey(const Key('capacity-items-card')), findsNothing);
      expect(wizard.state.data.currency, 'EUR');
      expect(wizard.state.data.pricePerKg, 8);
      expect(wizard.state.data.priceTouched, isFalse);
      expect(priceShown(tester), '8');
      expect(find.text('Prix conseillé'), findsOneWidget);
      // Le prix est prérempli : l'écran est toujours complet.
      expect(wizard.next(cardUsable: false, mobileMoneyUsable: false), isTrue);
      expect(wizard.state.step, TripWizardStep.itemPrices);
      verify(
        () => suggestions.getSuggestions(
          departureCity: 'Paris',
          arrivalCity: 'Dakar',
          currency: 'EUR',
        ),
      ).called(1);
    });

    testWidgets('a suggestion above the ceiling is clamped', (tester) async {
      when(
        () => suggestions.getSuggestions(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          currency: any(named: 'currency'),
        ),
      ).thenAnswer((_) async => _suggestion(pricePerKg: 400));

      await pump(tester);

      expect(wizard.state.data.pricePerKg, 25);
      expect(priceShown(tester), '25');
    });

    testWidgets('without a route price the embedded median is shown', (
      tester,
    ) async {
      when(
        () => suggestions.getSuggestions(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          currency: any(named: 'currency'),
        ),
      ).thenAnswer((_) async => null);

      await pump(tester);

      expect(wizard.state.data.pricePerKg, 8);
      expect(find.text('Prix conseillé'), findsOneWidget);
    });

    testWidgets('the price shows at once, before the route answers', (
      tester,
    ) async {
      final pending = Completer<TripPriceSuggestion?>();
      when(
        () => suggestions.getSuggestions(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          currency: any(named: 'currency'),
        ),
      ).thenAnswer((_) => pending.future);

      await pump(tester);
      expect(priceShown(tester), '8');

      pending.complete(_suggestion(pricePerKg: 9.5));
      await settle(tester);
      expect(priceShown(tester), '9,5');
      expect(wizard.state.data.priceTouched, isFalse);
    });

    testWidgets('price steps by 0.5 and a touched price is kept', (
      tester,
    ) async {
      final pending = Completer<TripPriceSuggestion?>();
      when(
        () => suggestions.getSuggestions(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          currency: any(named: 'currency'),
        ),
      ).thenAnswer((_) => pending.future);
      await pump(tester);

      await tapKey(tester, 'capacity-price-increase');
      expect(wizard.state.data.pricePerKg, 8.5);
      expect(wizard.state.data.priceTouched, isTrue);
      expect(priceShown(tester), '8,5');
      expect(find.text('Prix conseillé'), findsNothing);

      // La route répond après le geste : le prix du voyageur reste.
      pending.complete(_suggestion(pricePerKg: 11));
      await settle(tester);
      expect(wizard.state.data.pricePerKg, 8.5);

      await tapKey(tester, 'capacity-price-decrease');
      await tapKey(tester, 'capacity-price-decrease');
      expect(wizard.state.data.pricePerKg, 7.5);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripPriceAdjusted,
          properties: {'direction': 'up', 'from_suggested': true},
        ),
      ).called(1);
    });

    testWidgets('reset goes back to the suggested price', (tester) async {
      await pump(tester);
      await tapKey(tester, 'capacity-price-increase');
      await tapKey(tester, 'capacity-price-increase');
      expect(wizard.state.data.pricePerKg, 9);

      expect(
        find.text('Revenir au prix conseillé (${money(8)})'),
        findsOneWidget,
      );
      await tapKey(tester, 'capacity-price-reset');

      expect(wizard.state.data.pricePerKg, 8);
      expect(wizard.state.data.priceTouched, isFalse);
      expect(find.text('Prix conseillé'), findsOneWidget);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripPriceResetToSuggested,
          properties: any(named: 'properties'),
        ),
      ).called(1);
    });

    testWidgets('the price stops at the bounds', (tester) async {
      await pump(
        tester,
        data: _route().copyWith(pricePerKg: 25.0, priceTouched: true),
      );
      await tester.tap(find.byKey(const Key('capacity-price-increase')));
      await settle(tester);
      expect(wizard.state.data.pricePerKg, 25);

      wizard.update((d) => d.copyWith(pricePerKg: 3.0));
      await settle(tester);
      await tester.tap(find.byKey(const Key('capacity-price-decrease')));
      await settle(tester);
      expect(wizard.state.data.pricePerKg, 3);
    });

    testWidgets('gain sentence equals kg x price', (tester) async {
      await pump(tester);

      expect(
        find.text('Si tous vos kilos partent, vous recevez ${money(23 * 8)}'),
        findsOneWidget,
      );

      // Les kilos réglés à l'écran d'avant comptent.
      wizard.update((d) => d.copyWith(availableKg: 10));
      await settle(tester);
      expect(
        find.text('Si tous vos kilos partent, vous recevez ${money(10 * 8)}'),
        findsOneWidget,
      );

      await tapKey(tester, 'capacity-price-increase');
      expect(
        find.text('Si tous vos kilos partent, vous recevez ${money(10 * 8.5)}'),
        findsOneWidget,
      );
    });

    testWidgets('a departure from Dakar prices in CFA francs', (tester) async {
      when(
        () => suggestions.getSuggestions(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          currency: 'XOF',
        ),
      ).thenAnswer((_) async => _suggestion(currency: 'XOF', pricePerKg: 2000));

      await pump(
        tester,
        data: _route(from: 'SN', to: 'FR'),
      );

      expect(wizard.state.data.currency, 'XOF');
      expect(wizard.state.data.pricePerKg, 2000);
      expect(find.text('F CFA / kg'), findsOneWidget);
      // Pas de demi-franc : le pas reste celui du sélecteur habituel.
      await tapKey(tester, 'capacity-price-increase');
      expect(wizard.state.data.pricePerKg! > 2000, isTrue);
      expect(wizard.state.data.pricePerKg! % 1, 0);
    });

    testWidgets('the currency of the wizard wins over the country', (
      tester,
    ) async {
      await pump(
        tester,
        data: _route().copyWith(currency: 'XOF', currencyChosen: true),
      );

      expect(wizard.state.data.currency, 'XOF');
      expect(find.text('F CFA / kg'), findsOneWidget);
    });

    testWidgets('a route price in another currency is ignored', (tester) async {
      when(
        () => suggestions.getSuggestions(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          currency: any(named: 'currency'),
        ),
      ).thenAnswer((_) async => _suggestion(currency: 'USD', pricePerKg: 20));

      await pump(tester);

      expect(wizard.state.data.pricePerKg, 8);
    });

    testWidgets('without the price cubits the embedded median is used', (
      tester,
    ) async {
      await pump(tester, withCubits: false);

      expect(wizard.state.data.pricePerKg, 8);
      expect(find.byKey(const Key('capacity-price-card')), findsOneWidget);
      verifyNever(
        () => suggestions.getSuggestions(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          currency: any(named: 'currency'),
        ),
      );

      await tapKey(tester, 'capacity-price-increase');
      expect(wizard.state.data.pricePerKg, 8.5);
    });

    testWidgets('a price already set is not overwritten when coming back', (
      tester,
    ) async {
      await pump(
        tester,
        data: _route().copyWith(pricePerKg: 12.0, priceTouched: true),
      );

      expect(wizard.state.data.pricePerKg, 12);
      expect(priceShown(tester), '12');
    });
  });

  group('prix par article', () {
    Future<void> withGrid() async {
      when(() => gridRepository.getItems()).thenAnswer((_) async => [_phone]);
    }

    testWidgets('grid toggle default on for gp pro with grid', (tester) async {
      await withGrid();
      await pump(tester, step: TripWizardStep.itemPrices, isGpPro: true);

      expect(find.text('Des prix par article ?'), findsOneWidget);
      expect(
        find.text(
          "Pour les objets qu'on ne pèse pas : valise, téléphone, carton… "
          'Facultatif.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('capacity-price-card')), findsNothing);
      expect(wizard.state.data.itemPricesOn, isTrue);
      final toggle = tester.widget<SwitchListTile>(
        find.byKey(const Key('item-prices-switch')),
      );
      expect(toggle.value, isTrue);
      expect(find.text('Vos prix par article'), findsOneWidget);
      expect(find.text('Préremplis avec les prix de la route'), findsOneWidget);
      expect(find.text('Téléphone'), findsOneWidget);
      expect(find.text('Modifier mes prix'), findsOneWidget);
      expect(
        find.text('Le reste est compté au kilo, à ${money(8)}/kg.'),
        findsOneWidget,
      );
      // Valeur d'office : aucun geste du voyageur à mesurer.
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: any(named: 'properties'),
        ),
      );
    });

    testWidgets('grid toggle default on for a company with grid', (
      tester,
    ) async {
      await withGrid();
      await pump(tester, step: TripWizardStep.itemPrices, isCompany: true);

      expect(wizard.state.data.itemPricesOn, isTrue);
    });

    testWidgets('grid toggle off for particulier', (tester) async {
      await withGrid();
      await pump(tester, step: TripWizardStep.itemPrices);

      expect(wizard.state.data.itemPricesOn, isFalse);
      expect(
        find.text('Désactivés : seulement le prix au kilo'),
        findsOneWidget,
      );
      expect(find.text('Téléphone'), findsNothing);
      expect(find.text('Modifier mes prix'), findsNothing);
    });

    testWidgets('grid toggle off for gp pro without grid', (tester) async {
      await pump(tester, step: TripWizardStep.itemPrices, isGpPro: true);

      expect(wizard.state.data.itemPricesOn, isFalse);
    });

    testWidgets('the default waits for a grid that arrives late', (
      tester,
    ) async {
      final pending = Completer<List<PriceGridItemModel>>();
      when(() => gridRepository.getItems()).thenAnswer((_) => pending.future);
      tester.view.physicalSize = const Size(360 * 3, 3200 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      wizard = TripWizardCubit(analytics, isCompany: false, isGpPro: true)
        ..update((_) => _route())
        ..goTo(TripWizardStep.itemPrices);
      price = TripPriceSuggestionCubit(suggestions, analytics);
      grid = TripWizardGridCubit(gridRepository);
      addTearDown(wizard.close);
      addTearDown(price.close);
      addTearDown(grid.close);
      unawaited(grid.load());
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider.value(value: wizard),
                BlocProvider.value(value: price),
                BlocProvider.value(value: grid),
              ],
              child: const SingleChildScrollView(child: ItemPricesStep()),
            ),
          ),
        ),
      );
      await settle(tester);
      expect(wizard.state.data.itemPricesOn, isFalse);

      pending.complete([_phone]);
      await settle(tester);
      await settle(tester);

      expect(wizard.state.data.itemPricesOn, isTrue);
    });

    testWidgets('turning on with a grid just includes it', (tester) async {
      await withGrid();
      var opened = 0;
      await pump(
        tester,
        step: TripWizardStep.itemPrices,
        openPriceGrid: (_, _) async => opened++,
      );

      await tapKey(tester, 'item-prices-switch');

      expect(wizard.state.data.itemPricesOn, isTrue);
      expect(opened, 0);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: {'enabled': true, 'flow': 'wizard'},
        ),
      ).called(1);

      await tapKey(tester, 'item-prices-switch');
      expect(wizard.state.data.itemPricesOn, isFalse);
      expect(find.text('Téléphone'), findsNothing);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: {'enabled': false, 'flow': 'wizard'},
        ),
      ).called(1);
    });

    testWidgets(
      'turning on without grid opens editor prefilled and stays on after save',
      (tester) async {
        List<PriceGridSuggestion>? received;
        await pump(
          tester,
          step: TripWizardStep.itemPrices,
          openPriceGrid: (_, suggestions) async {
            received = suggestions;
            // L'éditeur enregistre la grille avant de se fermer.
            when(
              () => gridRepository.getItems(),
            ).thenAnswer((_) async => [_phone]);
          },
        );

        await tapKey(tester, 'item-prices-switch');
        await settle(tester);

        expect(received, const [
          PriceGridSuggestion(label: 'Ordinateur', unitPriceNet: 40),
        ]);
        expect(wizard.state.data.itemPricesOn, isTrue);
        expect(find.text('Téléphone'), findsOneWidget);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.tripItemPricesOpened,
            properties: {'source': 'step', 'suggested_items_count': 1},
          ),
        ).called(1);
        verify(
          () => analytics.logEvent(
            AnalyticsEvents.tripItemPricesToggled,
            properties: {'enabled': true, 'flow': 'wizard'},
          ),
        ).called(1);
      },
    );

    testWidgets('stays off when editor closed without grid', (tester) async {
      var opened = 0;
      await pump(
        tester,
        step: TripWizardStep.itemPrices,
        openPriceGrid: (_, _) async => opened++,
      );

      await tapKey(tester, 'item-prices-switch');
      await settle(tester);

      expect(opened, 1);
      expect(wizard.state.data.itemPricesOn, isFalse);
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('item-prices-switch')))
            .value,
        isFalse,
      );
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: any(named: 'properties'),
        ),
      );
    });

    testWidgets('the editor opens vierge when the route has no prices', (
      tester,
    ) async {
      when(
        () => suggestions.getSuggestions(
          departureCity: any(named: 'departureCity'),
          arrivalCity: any(named: 'arrivalCity'),
          currency: any(named: 'currency'),
        ),
      ).thenAnswer((_) async => _suggestion(items: const []));
      List<PriceGridSuggestion>? received;
      await pump(
        tester,
        step: TripWizardStep.itemPrices,
        openPriceGrid: (_, s) async => received = s,
      );

      await tapKey(tester, 'item-prices-switch');

      expect(received, isEmpty);
    });

    testWidgets('edit my prices opens the editor and refreshes the grid', (
      tester,
    ) async {
      await withGrid();
      List<PriceGridSuggestion>? received;
      await pump(
        tester,
        step: TripWizardStep.itemPrices,
        isGpPro: true,
        openPriceGrid: (_, s) async {
          received = s;
          when(() => gridRepository.getItems()).thenAnswer(
            (_) async => [
              _phone,
              const PriceGridItemModel(
                id: 'p2',
                label: 'Parfum',
                unitPriceNet: 15,
                unitPriceDisplay: 16.5,
                position: 1,
              ),
            ],
          );
        },
      );

      await tapKey(tester, 'item-prices-edit');
      await settle(tester);

      expect(received, isNotNull);
      expect(wizard.state.data.itemPricesOn, isTrue);
      expect(find.text('Parfum'), findsOneWidget);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesOpened,
          properties: {'source': 'card_edit', 'suggested_items_count': 1},
        ),
      ).called(1);
    });

    testWidgets('emptying the grid in the editor turns the switch off', (
      tester,
    ) async {
      await withGrid();
      await pump(
        tester,
        step: TripWizardStep.itemPrices,
        isGpPro: true,
        openPriceGrid: (_, _) async => when(
          () => gridRepository.getItems(),
        ).thenAnswer((_) async => const []),
      );
      expect(wizard.state.data.itemPricesOn, isTrue);

      await tapKey(tester, 'item-prices-edit');
      await settle(tester);

      expect(wizard.state.data.itemPricesOn, isFalse);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: {'enabled': false, 'flow': 'wizard'},
        ),
      ).called(1);
    });

    testWidgets('a toggle during the grid read waits for it', (tester) async {
      final pending = Completer<List<PriceGridItemModel>>();
      when(() => gridRepository.getItems()).thenAnswer((_) => pending.future);
      var opened = 0;
      tester.view.physicalSize = const Size(360 * 3, 3200 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      wizard = TripWizardCubit(analytics, isCompany: false, isGpPro: false)
        ..update((_) => _route())
        ..goTo(TripWizardStep.itemPrices);
      price = TripPriceSuggestionCubit(suggestions, analytics);
      grid = TripWizardGridCubit(gridRepository);
      addTearDown(wizard.close);
      addTearDown(price.close);
      addTearDown(grid.close);
      unawaited(grid.load());
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          locale: AppL10n.fr,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider.value(value: wizard),
                BlocProvider.value(value: price),
                BlocProvider.value(value: grid),
              ],
              child: SingleChildScrollView(
                child: ItemPricesStep(openPriceGrid: (_, _) async => opened++),
              ),
            ),
          ),
        ),
      );
      await settle(tester);

      await tapKey(tester, 'item-prices-switch');
      // La grille se lit encore : rien ne s'ouvre, rien ne s'allume.
      expect(opened, 0);
      expect(wizard.state.data.itemPricesOn, isFalse);

      pending.complete([_phone]);
      await settle(tester);
      await settle(tester);

      // Une grille existait : elle est incluse, l'éditeur ne s'ouvre pas.
      expect(opened, 0);
      expect(wizard.state.data.itemPricesOn, isTrue);
    });

    testWidgets('included prices without a grid are switched off silently', (
      tester,
    ) async {
      await pump(
        tester,
        step: TripWizardStep.itemPrices,
        isGpPro: true,
        data: _route().copyWith(itemPricesOn: true),
      );

      expect(wizard.state.data.itemPricesOn, isFalse);
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('item-prices-switch')))
            .value,
        isFalse,
      );
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: any(named: 'properties'),
        ),
      );
    });

    testWidgets('without the grid cubit the switch opens the editor', (
      tester,
    ) async {
      var opened = 0;
      await pump(
        tester,
        step: TripWizardStep.itemPrices,
        withCubits: false,
        openPriceGrid: (_, _) async => opened++,
      );

      await tapKey(tester, 'item-prices-switch');

      expect(opened, 1);
      expect(wizard.state.data.itemPricesOn, isFalse);
    });

    testWidgets('a company with a grid lists its items', (tester) async {
      await withGrid();
      await pump(tester, step: TripWizardStep.itemPrices, isCompany: true);

      expect(find.byKey(const Key('item-prices-row-0')), findsOneWidget);
    });

    testWidgets("« Non, c'est bon comme ça » switches them off and moves on", (
      tester,
    ) async {
      await withGrid();
      await pump(tester, step: TripWizardStep.itemPrices, isGpPro: true);
      expect(wizard.state.data.itemPricesOn, isTrue);
      expect(find.text("Non, c'est bon comme ça"), findsOneWidget);
      // Prix inclus : la phrase dit ce que le bouton éteint.
      expect(
        find.text(
          "Passe à l'écran suivant sans prix par article ; le prix au kilo "
          'reste.',
        ),
        findsOneWidget,
      );

      await tester.ensureVisible(find.byKey(const Key('item-prices-decline')));
      await tapKey(tester, 'item-prices-decline');

      expect(wizard.state.data.itemPricesOn, isFalse);
      expect(wizard.state.step, TripWizardStep.content);
      // Le prix au kilo reste.
      expect(wizard.state.data.pricePerKg, 8);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: {'enabled': false, 'flow': 'wizard'},
        ),
      ).called(1);
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepSkipped,
          properties: {'step': 7, 'flow': 'wizard'},
        ),
      ).called(1);
    });

    testWidgets("« Non, c'est bon » with prices already off only moves on", (
      tester,
    ) async {
      await pump(tester, step: TripWizardStep.itemPrices);
      expect(wizard.state.data.itemPricesOn, isFalse);
      // Rien à éteindre : pas de phrase sous le bouton.
      expect(find.byKey(const Key('item-prices-decline-hint')), findsNothing);

      await tester.ensureVisible(find.byKey(const Key('item-prices-decline')));
      await tapKey(tester, 'item-prices-decline');

      expect(wizard.state.step, TripWizardStep.content);
      verifyNever(
        () => analytics.logEvent(
          AnalyticsEvents.tripItemPricesToggled,
          properties: any(named: 'properties'),
        ),
      );
      verify(
        () => analytics.logEvent(
          AnalyticsEvents.tripCreateStepSkipped,
          properties: {'step': 7, 'flow': 'wizard'},
        ),
      ).called(1);
    });

    testWidgets('the route prices prefill the editor even without the price '
        'screen', (tester) async {
      List<PriceGridSuggestion>? received;
      await pump(
        tester,
        step: TripWizardStep.itemPrices,
        openPriceGrid: (_, s) async => received = s,
      );
      // L'écran pose lui-même la devise et le prix conseillé de la route.
      expect(wizard.state.data.currency, 'EUR');
      expect(wizard.state.data.pricePerKg, 8);

      await tapKey(tester, 'item-prices-switch');
      expect(received, const [
        PriceGridSuggestion(label: 'Ordinateur', unitPriceNet: 40),
      ]);
    });
  });

  group('propositions de prix', () {
    testWidgets('negotiable on by default', (tester) async {
      await pump(tester);

      expect(wizard.state.data.negotiable, isTrue);
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('negotiable-toggle')))
            .value,
        isTrue,
      );
      expect(find.text("J'accepte les propositions de prix"), findsOneWidget);
      expect(find.text('Vous restez libre de refuser.'), findsOneWidget);
    });

    testWidgets('turning negotiable off is kept', (tester) async {
      await pump(tester);

      await tapKey(tester, 'negotiable-toggle');

      expect(wizard.state.data.negotiable, isFalse);
    });
  });

  group('mise en page', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final width in [320.0, 360.0]) {
        for (final dark in [false, true]) {
          final theme = dark ? 'sombre' : 'clair';
          testWidgets(
            'no overflow in ${locale.languageCode} at ${width.toInt()} dp ($theme)',
            (tester) async {
              when(
                () => gridRepository.getItems(),
              ).thenAnswer((_) async => [_phone]);
              for (final step in [
                TripWizardStep.kilos,
                TripWizardStep.price,
                TripWizardStep.itemPrices,
              ]) {
                await pump(
                  tester,
                  step: step,
                  isGpPro: true,
                  locale: locale,
                  width: width,
                  dark: dark,
                  data: _route().copyWith(
                    availableKg: 46,
                    pricePerKg: 8.5,
                    priceTouched: true,
                  ),
                );
                expect(tester.takeException(), isNull, reason: step.name);
              }
              // Écran des prix par article (le dernier monté).
              final edit = tester.getSize(
                find.byKey(const Key('item-prices-edit')),
              );
              expect(edit.height, kDonyMinTapTarget);
              await pump(
                tester,
                step: TripWizardStep.kilos,
                locale: locale,
                width: width,
                dark: dark,
              );
              for (final kg in [5, 10, 23, 32, 46]) {
                final size = tester.getSize(
                  find.byKey(Key('capacity-kg-shortcut-$kg')),
                );
                expect(size.height, 40);
              }
            },
          );
        }
      }

      testWidgets(
        "« Non, c'est bon comme ça » holds on one line at 360 dp in ${locale.languageCode}",
        (tester) async {
          await pump(tester, step: TripWizardStep.itemPrices, locale: locale);
          final button = find.byKey(const Key('item-prices-decline'));
          final label = find.descendant(
            of: button,
            matching: find.byType(Text),
          );
          // Ni rétréci par le `FittedBox` du bouton, ni sur deux lignes.
          expect(paintedScale(tester, label), closeTo(1, 1e-6));
          expect(tester.getSize(button).height, 54);
        },
      );
    }

    testWidgets('the measure sees a shrunk label (guard of the test)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const key = Key('long');
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 200,
                child: DonyButton(
                  key: key,
                  label: "Non, c'est bon comme ça, vraiment, merci beaucoup",
                  onPressed: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final label = find.descendant(
        of: find.byKey(key),
        matching: find.byType(Text),
      );
      expect(paintedScale(tester, label), lessThan(0.9));
    });

    testWidgets('the English labels read in English', (tester) async {
      await pump(tester, step: TripWizardStep.kilos, locale: AppL10n.en);
      expect(find.text('How many kilos are you taking?'), findsOneWidget);
      expect(find.text('Available kilos'), findsOneWidget);

      await pump(tester, locale: AppL10n.en);
      expect(find.text('What price per kilo?'), findsOneWidget);
      expect(find.text('Price per kilo'), findsOneWidget);
      expect(find.text('Suggested price'), findsOneWidget);
      expect(
        find.text('If all your kilos go, you receive ${money(23 * 8)}'),
        findsOneWidget,
      );

      await pump(tester, step: TripWizardStep.itemPrices, locale: AppL10n.en);
      expect(find.text('Prices per item?'), findsOneWidget);
      expect(find.text('Off: per-kilo price only'), findsOneWidget);
      expect(find.text("No, that's fine"), findsOneWidget);
      expect(find.byKey(const Key('item-prices-decline-hint')), findsNothing);

      // Allumé, la phrase apparaît, et disparaît quand on l'éteint.
      wizard.update((d) => d.copyWith(itemPricesOn: true));
      await settle(tester);
      expect(
        find.text('Moves on without item prices; the per-kilo price stays.'),
        findsOneWidget,
      );
      wizard.update((d) => d.copyWith(itemPricesOn: false));
      await settle(tester);
      expect(find.byKey(const Key('item-prices-decline-hint')), findsNothing);
    });
  });
}
