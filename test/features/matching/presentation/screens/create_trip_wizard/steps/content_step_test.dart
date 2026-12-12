import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/core/widgets/dony_icon.dart';
import 'package:dony/features/content_categories/data/content_category_model.dart';
import 'package:dony/features/content_categories/data/content_category_repository.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_content_catalog_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_cubit.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_data.dart';
import 'package:dony/features/matching/bloc/trip_wizard/trip_wizard_publish.dart';
import 'package:dony/features/matching/presentation/screens/create_trip_wizard/steps/content_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../widgets/trip_owner/trip_card_harness.dart' show loadAppFonts;

class _MockAnalytics extends Mock implements AnalyticsService {}

class _MockRepository extends Mock implements IContentCategoryRepository {}

void main() {
  late _MockAnalytics analytics;
  late TripWizardCubit wizard;

  setUpAll(() async {
    await loadAppFonts();
  });

  setUp(() {
    analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester, {
    TripWizardData? data,
    TripWizardContentCatalogCubit? catalog,
    Locale locale = AppL10n.fr,
    double width = 360,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width * 3, 3200 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    wizard = TripWizardCubit(analytics, isCompany: false, isGpPro: false)
      ..update((_) => data ?? const TripWizardData())
      ..goTo(TripWizardStep.content);
    addTearDown(wizard.close);
    if (catalog != null) addTearDown(catalog.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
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
              if (catalog != null) BlocProvider.value(value: catalog),
            ],
            child: const SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: ContentStep(),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Material chip(WidgetTester tester, String key) => tester.widget<Material>(
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(Material)),
  );

  ColorScheme scheme(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(ContentStep))).colorScheme;

  testWidgets('shows the texts of the mockup', (tester) async {
    await pump(tester);

    expect(find.text('Que prenez-vous dans votre valise ?'), findsOneWidget);
    expect(
      find.text('Facultatif. Les expéditeurs le voient avant de vous écrire.'),
      findsOneWidget,
    );
    expect(find.text("J'accepte"), findsOneWidget);
    expect(find.text('Je refuse'), findsOneWidget);
    expect(find.text('facultatif'), findsNWidgets(2));
    expect(
      find.text(
        'Armes, drogues, liquides inflammables et espèces sont toujours '
        'interdits.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('nothing preselected', (tester) async {
    await pump(tester);

    expect(wizard.state.data.accepted, isEmpty);
    expect(wizard.state.data.refused, isEmpty);
    final cs = scheme(tester);
    for (final c in fallbackCatalog) {
      expect(
        chip(tester, 'content-accepted-${c.label}').color,
        cs.surfaceContainerHighest,
        reason: c.label,
      );
    }
    expect(find.byKey(const Key('content-other-precision')), findsNothing);
  });

  testWidgets('the catalog labels are shown translated, no emoji', (
    tester,
  ) async {
    await pump(tester, locale: AppL10n.en);

    expect(find.text('Dry food'), findsNWidgets(2));
    expect(find.text('Documents & paperwork'), findsNWidgets(2));
    for (final c in fallbackCatalog) {
      expect(find.textContaining(c.emoji), findsNothing);
    }
  });

  testWidgets('an accepted chip is inverseSurface with a check icon', (
    tester,
  ) async {
    await pump(tester);

    await tapKey(tester, 'content-accepted-Livres');

    expect(wizard.state.data.accepted, ['Livres']);
    final cs = scheme(tester);
    expect(chip(tester, 'content-accepted-Livres').color, cs.inverseSurface);
    expect(
      find.descendant(
        of: find.byKey(const Key('content-accepted-Livres')),
        matching: find.byType(DonyIcon),
      ),
      findsOneWidget,
    );

    await tapKey(tester, 'content-accepted-Livres');
    expect(wizard.state.data.accepted, isEmpty);
    expect(
      chip(tester, 'content-accepted-Livres').color,
      cs.surfaceContainerHighest,
    );
  });

  testWidgets('a refused chip is terra50 with terra700 text and a ban icon', (
    tester,
  ) async {
    await pump(tester);

    await tapKey(tester, 'content-refused-Chaussures');

    expect(wizard.state.data.refused, ['Chaussures']);
    final cs = scheme(tester);
    expect(
      chip(tester, 'content-refused-Chaussures').color,
      cs.secondaryContainer,
    );
    expect(cs.secondaryContainer, DonyColors.terra50);
    expect(cs.onSecondaryContainer, DonyColors.terra700);
    final ban = tester.widget<DonyIcon>(
      find.descendant(
        of: find.byKey(const Key('content-refused-Chaussures')),
        matching: find.byType(DonyIcon),
      ),
    );
    expect(ban.name, 'ban');
  });

  testWidgets('accepting removes it from refused', (tester) async {
    await pump(tester);

    await tapKey(tester, 'content-refused-Livres');
    expect(wizard.state.data.refused, ['Livres']);
    expect(find.byKey(const Key('content-refused-Livres')), findsOneWidget);

    await tapKey(tester, 'content-accepted-Livres');

    expect(wizard.state.data.accepted, ['Livres']);
    expect(wizard.state.data.refused, isEmpty);
    // Ce qui est accepté n'est plus proposé au refus.
    expect(find.byKey(const Key('content-refused-Livres')), findsNothing);

    await tapKey(tester, 'content-accepted-Livres');
    expect(find.byKey(const Key('content-refused-Livres')), findsOneWidget);
    expect(wizard.state.data.refused, isEmpty);
  });

  testWidgets('other is not offered in the refused list', (tester) async {
    await pump(tester);

    expect(find.byKey(const Key('content-accepted-Autre')), findsOneWidget);
    expect(find.byKey(const Key('content-refused-Autre')), findsNothing);
  });

  testWidgets('other opens precision field', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('content-other-precision')), findsNothing);

    await tapKey(tester, 'content-accepted-Autre');

    expect(find.byKey(const Key('content-other-precision')), findsOneWidget);
    expect(find.text('Précisez ce que vous acceptez en « Autre »'), findsOne);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('content-other-precision')),
        matching: find.byType(TextField),
      ),
      'pièces auto',
    );
    expect(wizard.state.data.otherPrecision, 'pièces auto');

    await tapKey(tester, 'content-accepted-Autre');
    expect(find.byKey(const Key('content-other-precision')), findsNothing);
  });

  testWidgets('the precision typed before comes back with the field', (
    tester,
  ) async {
    await pump(
      tester,
      data: const TripWizardData(
        accepted: ['Autre'],
        otherPrecision: 'petit électroménager',
      ),
    );

    expect(find.text('petit électroménager'), findsOneWidget);
  });

  testWidgets('next with nothing selected passes', (tester) async {
    await pump(tester);

    expect(wizard.next(cardUsable: false, mobileMoneyUsable: false), isTrue);
    expect(wizard.state.step, TripWizardStep.summary);
  });

  testWidgets('next with other and an empty precision passes', (tester) async {
    await pump(tester);
    await tapKey(tester, 'content-accepted-Autre');

    expect(wizard.next(cardUsable: false, mobileMoneyUsable: false), isTrue);
    expect(wizard.state.step, TripWizardStep.summary);
  });

  testWidgets('the catalog comes from the cubit provided by the screen', (
    tester,
  ) async {
    final repository = _MockRepository();
    when(() => repository.getCategories()).thenAnswer(
      (_) async => const [
        ContentCategory(code: 'JEUX', label: 'Jeux de société', emoji: 'x'),
        ContentCategory(code: 'AUTRE', label: 'Autre', emoji: 'y'),
      ],
    );
    final catalog = TripWizardContentCatalogCubit(repository);
    await pump(tester, catalog: catalog);
    expect(find.text('Jeux de société'), findsNothing);

    await catalog.load();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Jeux de société'), findsNWidgets(2));
    expect(find.text('Livres'), findsNothing);
    await tapKey(tester, 'content-refused-Jeux de société');
    expect(wizard.state.data.refused, ['Jeux de société']);
  });

  testWidgets('contents carried by a draft but missing from the catalog stay '
      'visible and can be unselected', (tester) async {
    await pump(
      tester,
      data: const TripWizardData(accepted: ['Vélos'], refused: ['Meubles']),
    );

    expect(find.byKey(const Key('content-accepted-Vélos')), findsOneWidget);
    await tapKey(tester, 'content-refused-Meubles');
    expect(wizard.state.data.refused, isEmpty);
    await tapKey(tester, 'content-accepted-Vélos');
    expect(wizard.state.data.accepted, isEmpty);
  });

  group('mise en page', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      for (final width in [320.0, 360.0]) {
        testWidgets(
          'no overflow in ${locale.languageCode} at $width dp, chips 40 high',
          (tester) async {
            await pump(
              tester,
              locale: locale,
              width: width,
              data: const TripWizardData(
                accepted: ['Autre', 'Produits frais / périssables'],
                refused: ['Chaussures'],
              ),
            );

            expect(tester.takeException(), isNull);
            for (final c in fallbackCatalog) {
              expect(
                tester
                    .getSize(find.byKey(Key('content-accepted-${c.label}')))
                    .height,
                40,
                reason: c.label,
              );
            }
          },
        );
      }
    }
  });

  group('acceptedContentForPublish', () {
    test('nothing selected gives an empty list', () {
      expect(acceptedContentForPublish(const TripWizardData()), isEmpty);
    });

    test('plain selection is kept in order', () {
      expect(
        acceptedContentForPublish(
          const TripWizardData(accepted: ['Livres', 'Chaussures']),
        ),
        ['Livres', 'Chaussures'],
      );
    });

    test('other is replaced by its precision, commas removed', () {
      expect(
        acceptedContentForPublish(
          const TripWizardData(
            accepted: ['Livres', 'Autre'],
            otherPrecision: ' pièces auto,  petit électro ',
          ),
        ),
        ['Livres', 'pièces auto petit électro'],
      );
    });

    test('other without precision is dropped, not an error', () {
      expect(
        acceptedContentForPublish(
          const TripWizardData(accepted: ['Livres', 'Autre']),
        ),
        ['Livres'],
      );
      expect(
        acceptedContentForPublish(
          const TripWizardData(accepted: ['Autre'], otherPrecision: ' , '),
        ),
        isEmpty,
      );
    });
  });
}
