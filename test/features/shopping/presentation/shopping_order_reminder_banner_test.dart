import 'package:dony/core/design/design_system.dart';
import 'package:dony/features/matching/data/models/bid_model.dart';
import 'package:dony/features/shopping/data/models/shopping_view.dart';
import 'package:dony/features/shopping/presentation/shopping_order_reminder_banner.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/app_fonts.dart';
import '../../../helpers/button_label_fit.dart';
import '../../../helpers/shopping_fiche_test_helpers.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  setUpAll(loadAppFonts);

  Future<void> pump(
    WidgetTester tester,
    BidModel bid, {
    VoidCallback? onRegister,
    Locale locale = AppL10n.fr,
    double width = 400,
  }) async {
    tester.view.physicalSize = Size(width * 3, 2000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(DonySpacing.base),
            child: ShoppingOrderReminderBanner(
              bid: bid,
              onRegister: onRegister ?? () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('dernier jour pour commander : dit, puis trop tard une fois '
      'passé ; rien sans date', (tester) async {
    final line = find.byKey(const Key('shopping-reminder-order-before'));
    BidModel until(DateTime? day) =>
        shoppingTestBid(shopping: shoppingTestView(orderBefore: day));
    await pump(tester, until(DateTime(2100, 1, 14)));
    expect(find.text('À commander avant le 14 janv.'), findsOneWidget);
    await pump(tester, until(DateTime(2020, 1, 14)));
    expect(
      tester.widget<Text>(line).data,
      contains("votre achat risque d'arriver après le départ"),
    );
    // Trop tard : annuler se propose là où c'est dit.
    expect(find.byKey(const Key('shopping-reminder-cancel')), findsOneWidget);
    await pump(tester, until(null));
    expect(line, findsNothing);
    expect(find.byKey(const Key('shopping-reminder-cancel')), findsNothing);
  });

  testWidgets('étape 3 : boutique, prénom et « C’est commandé »', (
    tester,
  ) async {
    var registered = 0;
    await pump(tester, shoppingTestBid(), onRegister: () => registered++);

    expect(find.text('Vous avez payé chez Zara ?'), findsOneWidget);
    expect(
      find.text(
        'Enregistrez votre commande pour que Moussa sache quoi attendre.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text("C'est commandé"));
    await tester.pump();
    expect(registered, 1);
  });

  testWidgets('sans site du marchand : le texte reste, le bouton est dans '
      'le pied seulement', (tester) async {
    final bid = shoppingTestBid(
      shopping: shoppingTestView(merchantCode: null, merchantName: 'Decathlon'),
    );
    expect(ShoppingOrderReminderBanner.shows(bid), isTrue);
    expect(ShoppingOrderReminderBanner.carriesOrderButton(bid), isFalse);
    await pump(tester, bid);
    expect(find.text('Vous avez payé chez Decathlon ?'), findsOneWidget);
    expect(find.text("C'est commandé"), findsNothing);
    expect(find.byType(DonyButton), findsNothing);
  });

  test('avec un site du marchand, la bannière porte le bouton', () {
    expect(
      ShoppingOrderReminderBanner.carriesOrderButton(shoppingTestBid()),
      isTrue,
    );
  });

  testWidgets('sans prénom ni boutique : textes génériques', (tester) async {
    await pump(
      tester,
      shoppingTestBid(
        travelerName: null,
        shopping: shoppingTestView(merchantName: '  ', merchantCode: null),
      ),
    );
    expect(find.text('Vous avez payé chez le marchand ?'), findsOneWidget);
    expect(
      find.text(
        'Enregistrez votre commande pour que le voyageur sache quoi attendre.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('une commande existe : la bannière disparaît', (tester) async {
    final bid = shoppingTestBid(
      shopping: shoppingTestView(orders: [shoppingTestOrder()]),
    );
    expect(ShoppingOrderReminderBanner.shows(bid), isFalse);
    await pump(tester, bid);
    expect(find.text("C'est commandé"), findsNothing);
    expect(find.textContaining('Vous avez payé'), findsNothing);
  });

  test('seulement à l’étape 3 d’un achat en ligne', () {
    expect(ShoppingOrderReminderBanner.shows(shoppingTestBid()), isTrue);
    expect(
      ShoppingOrderReminderBanner.shows(
        shoppingTestBid(
          status: 'PENDING',
          shopping: shoppingTestView(state: ShoppingState.awaitingConsent),
        ),
      ),
      isFalse,
    );
    expect(
      ShoppingOrderReminderBanner.shows(
        shoppingTestBid(
          shopping: shoppingTestView(state: ShoppingState.receivedDeferred),
        ),
      ),
      isFalse,
    );
    // Reporté sans commande (étape 3 « Reporté ») : pas de rappel non plus.
    expect(
      ShoppingOrderReminderBanner.shows(
        shoppingTestBid(
          shopping: shoppingTestView(state: ShoppingState.deferred),
        ),
      ),
      isFalse,
    );
    expect(
      ShoppingOrderReminderBanner.shows(
        shoppingTestBid(parcelKind: 'STANDARD', withShopping: false),
      ),
      isFalse,
    );
  });

  for (final locale in [AppL10n.fr, AppL10n.en]) {
    testWidgets('360 dp ${locale.languageCode} : bouton sur une ligne, à '
        'taille normale', (tester) async {
      await pump(
        tester,
        shoppingTestBid(
          shopping: shoppingTestView(merchantName: 'Zalando Lounge Privé'),
        ),
        locale: locale,
        width: 360,
      );
      expect(tester.takeException(), isNull);
      expectDonyButtonLabelsFit(
        tester,
        find.byType(ShoppingOrderReminderBanner),
      );
    });
  }
}
