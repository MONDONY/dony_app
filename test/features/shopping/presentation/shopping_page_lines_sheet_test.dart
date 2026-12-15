import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_page_lines_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

final _addAnother = find.byKey(const Key('shopping-page-lines-add-another'));
final _footer = find.byKey(const Key('donyBottomSheetFooter'));

/// Feuille « Dans votre sélection » : les lignes de la page affichée,
/// chacune avec « Retirer », et « Ajouter une autre taille ».
void main() {
  late FakeShoppingImages images;
  late int addAnother;

  /// Adresse brute de la page : suivi compris, comme la WebView la donne.
  final page = Uri.parse(
    'https://www.zara.com/fr/fr/robe-p1.html?v1=2&utm_source=x#top',
  );

  setUpAll(loadAppFonts);

  setUp(() async {
    ShoppingSelectionStore.clear();
    final analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    images = FakeShoppingImages();
    addAnother = 0;
    await getIt.reset();
    getIt.registerFactory<ShoppingSelectionCubit>(
      () => ShoppingSelectionCubit(analytics, images),
    );
  });

  tearDown(() async {
    ShoppingSelectionStore.clear();
    await getIt.reset();
  });

  void seed(
    String localId, {
    String? options,
    String url = 'https://www.zara.com/fr/fr/robe-p1.html?v1=2',
    String name = 'Robe midi satinée',
  }) => ShoppingSelectionStore.add(
    ShoppingSelectionItem(
      localId: localId,
      merchantKey: 'zara',
      merchantCode: 'zara',
      merchantName: 'Zara',
      name: name,
      priceAmount: 39.95,
      priceCurrency: 'EUR',
      productUrl: Uri.parse(url),
      imageSourceUrl: null,
      localImagePath: '/selection/$localId.jpg',
      source: ShoppingItemSource.page,
      addedAt: DateTime(2026, 12, 15),
      options: options,
    ),
    asNewLine: true,
  );

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    double width = 400,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2400);
    tester.view.devicePixelRatio = 3;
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
              key: const Key('open-lines'),
              onPressed: () => unawaited(
                ShoppingPageLinesSheet.show(
                  context,
                  page: page,
                  onAddAnother: () => addAnother++,
                ),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open-lines')));
    await tester.pumpAndSettle();
  }

  Finder row(String localId) =>
      find.byKey(Key('shopping-page-lines-item-$localId'));
  Finder remove(String localId) =>
      find.byKey(Key('shopping-page-lines-remove-$localId'));

  testWidgets('lists the page lines, each with Retirer', (tester) async {
    seed('m', options: 'M');
    seed('l', options: 'L');
    seed('jupe', url: 'https://www.zara.com/fr/fr/jupe-p2.html', name: 'Jupe');
    await pump(tester);

    expect(find.text('Dans votre sélection'), findsOneWidget);
    expect(row('m'), findsOneWidget);
    expect(row('l'), findsOneWidget);
    expect(row('jupe'), findsNothing);
    expect(remove('m'), findsOneWidget);
    expect(remove('l'), findsOneWidget);

    await tester.tap(remove('m'));
    await tester.pumpAndSettle();
    expect(row('m'), findsNothing);
    expect(row('l'), findsOneWidget);
    expect(ShoppingSelectionStore.items.map((i) => i.localId), ['l', 'jupe']);
    expect(images.discarded, ['/selection/m.jpg']);
    expect(find.text('Dans votre sélection'), findsOneWidget);
    expect(addAnother, 0);
  });

  testWidgets('Ajouter une autre taille closes the sheet then calls '
      'onAddAnother', (tester) async {
    seed('m', options: 'M');
    await pump(tester);

    await tester.tap(_addAnother);
    // Une seule fois, même sur un double appui.
    await tester.tap(_addAnother, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Dans votre sélection'), findsNothing);
    expect(addAnother, 1);
    expect(ShoppingSelectionStore.items, hasLength(1));
  });

  testWidgets('removing the last line closes the sheet', (tester) async {
    seed('m', options: 'M');
    await pump(tester);

    await tester.tap(remove('m'));
    await tester.pumpAndSettle();

    expect(find.text('Dans votre sélection'), findsNothing);
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(addAnother, 0);
    expect(tester.takeException(), isNull);
  });

  group('label fits at 360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets(locale.languageCode, (tester) async {
        seed('m', options: 'M');
        await pump(tester, locale: locale, width: 360);
        expect(tester.takeException(), isNull);
        expect(
          find.descendant(of: _footer, matching: _addAnother),
          findsOneWidget,
        );
        expectDonyButtonLabelsFit(tester, _footer);
      });
    }
  });
}
