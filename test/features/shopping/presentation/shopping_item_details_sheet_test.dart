import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/di/injection.dart';
import 'package:dony/core/services/analytics_events.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/shopping/bloc/shopping_selection_cubit.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_item_details_sheet.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_selection_test_doubles.dart';

class _MockAnalytics extends Mock implements AnalyticsService {}

final _less = find.byKey(const Key('shopping-details-quantity-less'));
final _more = find.byKey(const Key('shopping-details-quantity-more'));
final _quantity = find.byKey(const Key('shopping-details-quantity'));
final _options = find.byKey(const Key('shopping-details-options'));
final _name = find.byKey(const Key('shopping-details-name'));
final _price = find.byKey(const Key('shopping-details-price'));
final _photo = find.byKey(const Key('shopping-details-photo'));
final _save = find.byKey(const Key('shopping-details-save'));
final _skip = find.byKey(const Key('shopping-details-skip'));
final _footer = find.byKey(const Key('donyBottomSheetFooter'));

/// Feuille de précisions d'un article de la sélection (ancienne feuille
/// d'ajout à la main) : quantité de 1 à 99, précisions de 120 unités, nom,
/// prix et photo seulement quand ils manquent, « Passer » et « Valider »
/// côte à côte dans le pied collant, toute fermeture sans « Valider » vaut
/// « Passer », une seule fois.
void main() {
  late _MockAnalytics analytics;
  late FakeShoppingImages images;
  late Completer<void> closed;
  late List<String> events;

  setUpAll(loadAppFonts);

  setUp(() async {
    ShoppingSelectionStore.clear();
    DonySnackbar.clearDedup();
    analytics = _MockAnalytics();
    events = [];
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((call) async {
      events.add(call.positionalArguments.first as String);
    });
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

  /// Ligne de la sélection : lue sur sa fiche (prix et image), ou au titre
  /// de la page (sans l'un ni l'autre).
  ShoppingSelectionItem seed({
    String localId = 'l1',
    ShoppingItemSource source = ShoppingItemSource.page,
    int quantity = 1,
    String? options,
    String url = 'https://www.zara.com/fr/fr/robe-p1.html?v1=2',
  }) {
    final page = source == ShoppingItemSource.page;
    final item = ShoppingSelectionItem(
      localId: localId,
      merchantKey: 'zara',
      merchantCode: 'zara',
      merchantName: 'Zara',
      name: page ? 'Robe midi satinée' : 'Robe midi | ZARA',
      priceAmount: page ? 39.95 : null,
      priceCurrency: page ? 'EUR' : null,
      productUrl: Uri.parse(url),
      imageSourceUrl: null,
      localImagePath: page ? '/selection/$localId.jpg' : null,
      source: source,
      addedAt: DateTime(2026, 12, 15),
      quantity: quantity,
      options: options,
    );
    ShoppingSelectionStore.add(item, asNewLine: true);
    return item;
  }

  Future<void> pump(
    WidgetTester tester, {
    required String localId,
    bool justAdded = false,
    Locale locale = AppL10n.fr,
    double width = 400,
    Future<String?> Function()? pickPhoto,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    closed = Completer();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              key: const Key('open-details'),
              onPressed: () => unawaited(
                ShoppingItemDetailsSheet.show(
                  context,
                  localId: localId,
                  justAdded: justAdded,
                  pickPhoto: pickPhoto,
                ).then(closed.complete),
              ),
              child: const Text('ouvrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open-details')));
    await tester.pumpAndSettle();
  }

  String fieldText(WidgetTester tester, Finder field) => tester
      .widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      )
      .controller
      .text;

  /// Émissions de [event] depuis le début du test.
  int count(String event) => events.where((e) => e == event).length;

  testWidgets('title, link already cleaned and Valider stores the details', (
    tester,
  ) async {
    seed(source: ShoppingItemSource.title);
    await pump(tester, localId: 'l1', justAdded: true);

    expect(find.text('Ajouté à votre sélection'), findsOneWidget);
    expect(
      find.text('https://www.zara.com/fr/fr/robe-p1.html?v1=2'),
      findsOneWidget,
    );
    expect(fieldText(tester, _name), 'Robe midi | ZARA');

    await tester.tap(_more);
    await tester.pump();
    await tester.enterText(_options, 'M, bleu marine');
    await tester.enterText(_name, 'Robe midi satinée');
    await tester.enterText(_price, '29,99');
    await tester.pumpAndSettle();
    await tester.tap(_save);
    await tester.pumpAndSettle();
    await closed.future;

    final item = ShoppingSelectionStore.items.single;
    expect(item.quantity, 2);
    expect(item.options, 'M, bleu marine');
    expect(item.name, 'Robe midi satinée');
    expect(item.priceAmount, 29.99);
    expect(item.priceCurrency, 'EUR');
    expect(count(AnalyticsEvents.shoppingSelectionDetailsSaved), 1);
    expect(count(AnalyticsEvents.shoppingSelectionDetailsSkipped), 0);
  });

  testWidgets('title of an item already there', (tester) async {
    seed();
    await pump(tester, localId: 'l1');
    expect(find.text("Précisions de l'article"), findsOneWidget);
    expect(find.text('Ajouté à votre sélection'), findsNothing);
  });

  testWidgets('quantity stays within 1 and 99', (tester) async {
    seed(quantity: 98);
    seed(localId: 'l2', url: 'https://www.zara.com/fr/fr/jupe-p2.html');
    await pump(tester, localId: 'l1');

    expect(tester.widget<Text>(_quantity).data, '98');
    await tester.tap(_more);
    await tester.pump();
    expect(tester.widget<Text>(_quantity).data, '99');
    expect(tester.widget<IconButton>(_more).onPressed, isNull);
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(ShoppingSelectionStore.byLocalId('l1')!.quantity, 99);

    await pump(tester, localId: 'l2');
    expect(tester.widget<Text>(_quantity).data, '1');
    expect(tester.widget<IconButton>(_less).onPressed, isNull);
    await tester.tap(_more);
    await tester.pump();
    expect(tester.widget<IconButton>(_less).onPressed, isNotNull);
    await tester.tap(_less);
    await tester.pump();
    expect(tester.widget<Text>(_quantity).data, '1');
  });

  testWidgets('options stop at 120 characters', (tester) async {
    seed();
    await pump(tester, localId: 'l1');

    await tester.enterText(_options, 'a' * 130);
    await tester.pump();
    expect(fieldText(tester, _options), 'a' * 120);

    // Mesure du back : unités UTF-16, sans couper un émoji en deux.
    await tester.enterText(_options, '😀' * 61);
    await tester.pump();
    expect(fieldText(tester, _options), '😀' * 60);
    expect(fieldText(tester, _options).length, 120);

    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(ShoppingSelectionStore.items.single.options!.length, 120);
  });

  test('ShoppingUtf16LengthFormatter keeps a text already short enough', () {
    const formatter = ShoppingUtf16LengthFormatter(3);
    const value = TextEditingValue(text: 'abc');
    expect(formatter.formatEditUpdate(TextEditingValue.empty, value), value);
  });

  group('ShoppingUtf16LengthFormatter', () {
    const formatter = ShoppingUtf16LengthFormatter(120);
    final full = 'a' * 120;

    test('typing in the middle at 120 erases nothing', () {
      final old = TextEditingValue(
        text: full,
        selection: const TextSelection.collapsed(offset: 60),
      );
      final typed = TextEditingValue(
        text: '${'a' * 60}b${'a' * 60}',
        selection: const TextSelection.collapsed(offset: 61),
      );
      expect(formatter.formatEditUpdate(old, typed), old);
    });

    test('a paste in the middle is cut, the end kept, the cursor after the '
        'insertion', () {
      final old = TextEditingValue(
        text: '${'a' * 50}${'z' * 60}',
        selection: const TextSelection.collapsed(offset: 50),
      );
      final pasted = TextEditingValue(
        text: '${'a' * 50}${'0123456789' * 2}${'z' * 60}',
        selection: const TextSelection.collapsed(offset: 70),
      );
      final result = formatter.formatEditUpdate(old, pasted);
      expect(result.text, '${'a' * 50}0123456789${'z' * 60}');
      expect(result.text.length, 120);
      expect(result.selection, const TextSelection.collapsed(offset: 60));
    });

    test('a paste over a selection replaces it within the limit', () {
      final old = TextEditingValue(
        text: '${'a' * 110}bbbbb',
        selection: const TextSelection(baseOffset: 110, extentOffset: 115),
      );
      final pasted = TextEditingValue(
        text: '${'a' * 110}${'c' * 20}',
        selection: const TextSelection.collapsed(offset: 130),
      );
      final result = formatter.formatEditUpdate(old, pasted);
      expect(result.text, '${'a' * 110}${'c' * 10}');
      expect(result.selection, const TextSelection.collapsed(offset: 120));
    });

    test('an emoji never split, no room left keeps the old value', () {
      final old = TextEditingValue(
        text: 'a' * 119,
        selection: const TextSelection.collapsed(offset: 119),
      );
      final emoji = TextEditingValue(
        text: '${'a' * 119}😀',
        selection: const TextSelection.collapsed(offset: 121),
      );
      expect(formatter.formatEditUpdate(old, emoji), old);
    });

    test('a value with a valid composing region passes untouched, then is '
        'cut when the composition ends', () {
      final old = TextEditingValue(
        text: 'a' * 115,
        selection: const TextSelection.collapsed(offset: 115),
      );
      final composing = TextEditingValue(
        text: '${'a' * 115}bonjour',
        selection: const TextSelection.collapsed(offset: 122),
        composing: const TextRange(start: 115, end: 122),
      );
      expect(formatter.formatEditUpdate(old, composing), composing);

      final ended = TextEditingValue(
        text: '${'a' * 115}bonjour',
        selection: const TextSelection.collapsed(offset: 122),
      );
      final result = formatter.formatEditUpdate(composing, ended);
      expect(result.text, '${'a' * 115}bonjo');
      expect(result.selection, const TextSelection.collapsed(offset: 120));
      expect(result.composing, TextRange.empty);
    });
  });

  testWidgets('price only without price, name only for a title item, photo '
      'only without image', (tester) async {
    seed();
    await pump(tester, localId: 'l1');
    expect(_options, findsOneWidget);
    expect(_name, findsNothing);
    expect(_price, findsNothing);
    expect(_photo, findsNothing);
    await tester.tap(_skip);
    await tester.pumpAndSettle();

    seed(
      localId: 'l2',
      source: ShoppingItemSource.title,
      url: 'https://www.zara.com/fr/fr/jupe-p2.html',
    );
    await pump(tester, localId: 'l2');
    expect(_name, findsOneWidget);
    expect(_price, findsOneWidget);
    expect(_photo, findsOneWidget);
  });

  testWidgets('the price currency defaults to another item of the shop', (
    tester,
  ) async {
    ShoppingSelectionStore.update(seed().copyWith(priceCurrency: 'GBP'));
    seed(
      localId: 'l2',
      source: ShoppingItemSource.title,
      url: 'https://www.zara.com/fr/fr/jupe-p2.html',
    );
    await pump(tester, localId: 'l2');
    await tester.enterText(_price, '35');
    await tester.pumpAndSettle();
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(ShoppingSelectionStore.byLocalId('l2')!.priceCurrency, 'GBP');
  });

  testWidgets('an invalid price disables Valider', (tester) async {
    seed(source: ShoppingItemSource.title);
    await pump(tester, localId: 'l1');
    await tester.enterText(_price, '0');
    await tester.pumpAndSettle();
    expect(tester.widget<DonyButton>(_save).onPressed, isNull);
    await tester.enterText(_price, '');
    await tester.pumpAndSettle();
    expect(tester.widget<DonyButton>(_save).onPressed, isNotNull);
    await tester.enterText(_name, '   ');
    await tester.pumpAndSettle();
    expect(tester.widget<DonyButton>(_save).onPressed, isNull);
  });

  // Recette du 17/12 (SEL-10, SEL-11) : séparateurs de milliers, plafond.
  group('typed price', () {
    const positive = 'Indiquez un montant supérieur à 0.';
    const ceiling = 'Indiquez un montant de 100 000 au plus.';

    bool saveEnabled(WidgetTester tester) =>
        tester.widget<DonyButton>(_save).onPressed != null;

    Future<double?> saved(WidgetTester tester, String typed) async {
      ShoppingSelectionStore.clear();
      seed(source: ShoppingItemSource.title);
      await pump(tester, localId: 'l1');
      await tester.enterText(_price, typed);
      await tester.pumpAndSettle();
      expect(find.text(positive), findsNothing, reason: typed);
      expect(find.text(ceiling), findsNothing, reason: typed);
      expect(saveEnabled(tester), isTrue, reason: typed);
      await tester.tap(_save);
      await tester.pumpAndSettle();
      await closed.future;
      return ShoppingSelectionStore.items.single.priceAmount;
    }

    testWidgets('thousands separators : 1299 whatever the writing', (
      tester,
    ) async {
      for (final typed in ['1.299,00', '1,299.00', '1 299,00', '1299,00']) {
        expect(await saved(tester, typed), 1299, reason: typed);
      }
    });

    testWidgets('100000 is accepted, 39.955 is rounded to the cent', (
      tester,
    ) async {
      expect(await saved(tester, '100000'), 100000);
      expect(await saved(tester, '39.955'), 39.96);
    });

    testWidgets('above 100000 : the ceiling message, not « above 0 »', (
      tester,
    ) async {
      seed(source: ShoppingItemSource.title);
      await pump(tester, localId: 'l1');
      await tester.enterText(_price, '100000,01');
      await tester.pumpAndSettle();
      expect(find.text(ceiling), findsOneWidget);
      expect(find.text(positive), findsNothing);
      expect(saveEnabled(tester), isFalse);

      await tester.enterText(_price, '0');
      await tester.pumpAndSettle();
      expect(find.text(positive), findsOneWidget);
      expect(find.text(ceiling), findsNothing);
      expect(saveEnabled(tester), isFalse);
    });

    testWidgets('a price rounded to 0 says « above 0 »', (tester) async {
      seed(source: ShoppingItemSource.title);
      await pump(tester, localId: 'l1');
      await tester.enterText(_price, '0,004');
      await tester.pumpAndSettle();
      expect(find.text(positive), findsOneWidget);
      expect(saveEnabled(tester), isFalse);
    });

    testWidgets('ceiling message in English', (tester) async {
      seed(source: ShoppingItemSource.title);
      await pump(tester, localId: 'l1', locale: AppL10n.en);
      await tester.enterText(_price, '100000.01');
      await tester.pumpAndSettle();
      expect(find.text('Enter an amount of 100,000 or less.'), findsOneWidget);
      expect(saveEnabled(tester), isFalse);
    });
  });

  testWidgets('photo attached : handed to the selection under its id', (
    tester,
  ) async {
    seed(source: ShoppingItemSource.title);
    await pump(tester, localId: 'l1', pickPhoto: () async => '/tmp/p.jpg');
    await tester.tap(_photo);
    await tester.pumpAndSettle();
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(images.adopted.single, (path: '/tmp/p.jpg', localId: 'l1'));
    expect(
      ShoppingSelectionStore.items.single.localImagePath,
      '/selection/l1.jpg',
    );
  });

  testWidgets('closed without Valider : the picked photo is deleted', (
    tester,
  ) async {
    seed(source: ShoppingItemSource.title);
    await pump(tester, localId: 'l1', pickPhoto: () async => '/tmp/p.jpg');
    await tester.tap(_photo);
    await tester.pumpAndSettle();
    await tester.tap(_skip);
    await tester.pumpAndSettle();
    expect(images.adopted, isEmpty);
    expect(images.discarded, ['/tmp/p.jpg']);
    expect(ShoppingSelectionStore.items, hasLength(1));
  });

  testWidgets('Passer and swipe keep the item and call detailsSkipped once', (
    tester,
  ) async {
    seed();
    await pump(tester, localId: 'l1');
    await tester.enterText(_options, 'M');
    await tester.tap(_skip);
    await tester.pumpAndSettle();
    await closed.future;
    expect(ShoppingSelectionStore.items.single.options, isNull);
    expect(count(AnalyticsEvents.shoppingSelectionDetailsSkipped), 1);

    // Glissement vers le bas, puis toucher le fond : une fois chacun.
    await pump(tester, localId: 'l1');
    await tester.drag(
      find.text("Précisions de l'article"),
      const Offset(0, 900),
    );
    await tester.pumpAndSettle();
    await closed.future;
    await pump(tester, localId: 'l1');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await closed.future;

    expect(ShoppingSelectionStore.items, hasLength(1));
    expect(count(AnalyticsEvents.shoppingSelectionDetailsSkipped), 3);
    expect(count(AnalyticsEvents.shoppingSelectionDetailsSaved), 0);
  });

  testWidgets('Valider into an identical line merges and says so', (
    tester,
  ) async {
    seed(options: 'M');
    seed(localId: 'l2');
    await pump(tester, localId: 'l2');
    await tester.enterText(_options, ' m ');
    await tester.tap(_save);
    await tester.pumpAndSettle();
    await closed.future;
    await tester.pump();
    expect(ShoppingSelectionStore.items.single.quantity, 2);
    expect(
      find.text('Même article, mêmes précisions : la quantité est mise à jour'),
      findsOneWidget,
    );
  });

  group('Passer and Valider sit side by side in stickyBottom at 360 dp', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets(locale.languageCode, (tester) async {
        seed(source: ShoppingItemSource.title);
        await pump(tester, localId: 'l1', locale: locale, width: 360);
        expect(tester.takeException(), isNull);
        expect(find.descendant(of: _footer, matching: _save), findsOneWidget);
        expect(find.descendant(of: _footer, matching: _skip), findsOneWidget);
        expect(
          tester.getCenter(_save).dy,
          moreOrLessEquals(tester.getCenter(_skip).dy),
        );
        expect(
          tester.getCenter(_skip).dx,
          lessThan(tester.getCenter(_save).dx),
        );
        expectDonyButtonLabelsFit(tester, _footer);
      });
    }
  });

  testWidgets('keyboard closing during the exit animation throws nothing', (
    tester,
  ) async {
    seed(source: ShoppingItemSource.title);
    await pump(tester, localId: 'l1');
    await tester.tap(_options);
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();

    await tester.tap(_skip);
    await tester.pump(const Duration(milliseconds: 50));
    // Le clavier se replie pendant l'animation de sortie : les champs se
    // rebâtissent avec leurs contrôleurs encore vivants (FLUTTER-18).
    tester.view.resetViewInsets();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await closed.future;
  });
}
