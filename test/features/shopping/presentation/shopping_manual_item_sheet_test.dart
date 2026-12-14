import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_manual_item_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

final _name = find.byKey(const Key('shopping-manual-name'));
final _price = find.byKey(const Key('shopping-manual-price'));
final _link = find.byKey(const Key('shopping-manual-link'));
final _photo = find.byKey(const Key('shopping-manual-photo'));
final _submit = find.byKey(const Key('shopping-manual-submit'));
final _footer = find.byKey(const Key('donyBottomSheetFooter'));

const _badLinkFr =
    'Ce lien ne peut pas être ajouté : il doit commencer par https://';

/// « Ajouter l'article à la main » : nom et lien préremplis, prix et photo
/// facultatifs, lien `https` exigé, bouton dans le pied collant.
void main() {
  late FakeShoppingImages images;
  late Completer<ShoppingSelectionAdd?> result;

  setUpAll(loadAppFonts);

  setUp(() async {
    ShoppingSelectionStore.clear();
    DonySnackbar.clearDedup();
    final analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    images = FakeShoppingImages();
    await getIt.reset();
    getIt.registerFactory<ShoppingSelectionCubit>(
      () => ShoppingSelectionCubit(analytics, images),
    );
  });

  tearDown(() async {
    ShoppingSelectionStore.clear();
    await getIt.reset();
  });

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppL10n.fr,
    double width = 400,
    String title = 'Bouilloire électrique 1,7 L',
    Future<String?> Function()? pickPhoto,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    result = Completer();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              key: const Key('open-manual'),
              onPressed: () => unawaited(
                ShoppingManualItemSheet.show(
                  context,
                  productUrl: Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23'),
                  title: title,
                  merchantKey: 'amazon',
                  merchantCode: 'amazon',
                  merchantName: 'Amazon',
                  pickPhoto: pickPhoto,
                ).then(result.complete),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open-manual')));
    await tester.pumpAndSettle();
  }

  String fieldText(WidgetTester tester, Finder field) => tester
      .widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      )
      .controller
      .text;

  DonyButton submitButton(WidgetTester tester) =>
      tester.widget<DonyButton>(_submit);

  testWidgets('prefills title and link', (tester) async {
    await pump(tester);

    expect(find.text("Ajouter l'article à la main"), findsOneWidget);
    expect(fieldText(tester, _name), 'Bouilloire électrique 1,7 L');
    expect(fieldText(tester, _link), 'https://www.amazon.fr/dp/B0C1ABCD23');
    expect(fieldText(tester, _price), isEmpty);
    expect(submitButton(tester).onPressed, isNotNull);

    await tester.tap(_submit);
    await tester.pumpAndSettle();

    expect(await result.future, ShoppingSelectionAdd.added);
    expect(find.text("Ajouter l'article à la main"), findsNothing);
    final item = ShoppingSelectionStore.items.single;
    expect(item.name, 'Bouilloire électrique 1,7 L');
    expect(item.productUrl, Uri.parse('https://www.amazon.fr/dp/B0C1ABCD23'));
    expect(item.source, ShoppingItemSource.manual);
    expect(item.merchantKey, 'amazon');
  });

  testWidgets('refuses http link with the message', (tester) async {
    await pump(tester);

    await tester.enterText(_link, 'http://www.amazon.fr/dp/B0C1ABCD23');
    await tester.pumpAndSettle();

    expect(find.text(_badLinkFr), findsOneWidget);
    expect(submitButton(tester).onPressed, isNull);

    await tester.enterText(_link, 'https://www.amazon.fr/dp/B0C1ABCD23');
    await tester.pumpAndSettle();
    expect(find.text(_badLinkFr), findsNothing);
    expect(submitButton(tester).onPressed, isNotNull);
  });

  testWidgets('empty name : submit disabled', (tester) async {
    await pump(tester, title: '');
    expect(submitButton(tester).onPressed, isNull);
    await tester.enterText(_name, 'Bouilloire');
    await tester.pumpAndSettle();
    expect(submitButton(tester).onPressed, isNotNull);
  });

  testWidgets('price is optional', (tester) async {
    await pump(tester);
    // Sans prix : l'article part sans prix.
    await tester.tap(_submit);
    await tester.pumpAndSettle();
    final item = ShoppingSelectionStore.items.single;
    expect(item.priceAmount, isNull);
    expect(item.priceCurrency, isNull);
  });

  testWidgets('price typed with a comma : euros by default', (tester) async {
    await pump(tester);
    await tester.enterText(_price, '29,99');
    await tester.pumpAndSettle();
    await tester.tap(_submit);
    await tester.pumpAndSettle();
    final item = ShoppingSelectionStore.items.single;
    expect(item.priceAmount, 29.99);
    expect(item.priceCurrency, 'EUR');
  });

  testWidgets('another currency chosen', (tester) async {
    await pump(tester);
    await tester.enterText(_price, '35');
    await tester.tap(find.byKey(const Key('shopping-manual-currency')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('GBP').last);
    await tester.pumpAndSettle();
    await tester.tap(_submit);
    await tester.pumpAndSettle();
    final item = ShoppingSelectionStore.items.single;
    expect(item.priceAmount, 35);
    expect(item.priceCurrency, 'GBP');
  });

  testWidgets('photo attached : handed to the selection under its id', (
    tester,
  ) async {
    await pump(tester, pickPhoto: () async => '/tmp/dony_media_photo.jpg');
    await tester.tap(_photo);
    await tester.pumpAndSettle();
    await tester.tap(_submit);
    await tester.pumpAndSettle();

    final item = ShoppingSelectionStore.items.single;
    expect(images.adopted.single.path, '/tmp/dony_media_photo.jpg');
    expect(images.adopted.single.localId, item.localId);
    expect(item.localImagePath, isNotNull);
  });

  testWidgets('closed without adding : nothing added, the picked photo is '
      'deleted', (tester) async {
    await pump(tester, pickPhoto: () async => '/tmp/dony_media_photo.jpg');
    await tester.tap(_photo);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();

    expect(await result.future, isNull);
    expect(ShoppingSelectionStore.items, isEmpty);
    expect(images.discarded, ['/tmp/dony_media_photo.jpg']);
  });

  group('« Ajouter l article » lives in stickyBottom, one line at 360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets(locale.languageCode, (tester) async {
        await pump(tester, locale: locale, width: 360);
        expect(tester.takeException(), isNull);
        expect(find.descendant(of: _footer, matching: _submit), findsOneWidget);
        expectDonyButtonLabelsFit(tester, _footer);
      });
    }
  });
}
