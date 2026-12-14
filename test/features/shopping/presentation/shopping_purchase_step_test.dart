import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_controller.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

void main() {
  late _MockBidRepository repo;
  late ShoppingPurchaseController controller;
  late ValueNotifier<Set<String>> contents;
  late ValueNotifier<bool> otherSelected;
  late TextEditingController otherCtrl;
  late TextEditingController valueCtrl;

  // Fenêtre de livraison : aujourd'hui 13/12, départ le 18/12, 2 jours.
  final firstDate = DateTime(2026, 12, 13);
  final lastDate = DateTime(2026, 12, 16);

  setUpAll(() async {
    await initializeDateFormatting('fr');
    await initializeDateFormatting('en');
  });

  setUp(() {
    repo = _MockBidRepository();
    // Futur créé à l'appel, dans la zone du test (un Completer créé ici
    // resterait hors de l'horloge simulée de testWidgets).
    when(
      () => repo.uploadBidPhoto(any()),
    ).thenAnswer((_) async => 'bids/sender-1/panier.jpg');
    final analytics = _MockAnalytics();
    when(
      () => analytics.logEvent(any(), properties: any(named: 'properties')),
    ).thenAnswer((_) async {});
    controller = ShoppingPurchaseController(
      capture: BidPhotosCubit(repo, analytics),
    )..online.value = true;
    contents = ValueNotifier({});
    otherSelected = ValueNotifier(false);
    otherCtrl = TextEditingController();
    valueCtrl = TextEditingController();
  });

  tearDown(() {
    controller.dispose();
    contents.dispose();
    otherSelected.dispose();
    otherCtrl.dispose();
    valueCtrl.dispose();
  });

  Widget step({
    Set<CreateBidField> highlighted = const {},
    int attempt = 0,
    Locale locale = AppL10n.fr,
    double width = 360,
    Future<String?> Function()? pickCapture,
  }) => MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: width,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ShoppingPurchaseStep(
              controller: controller,
              header: const SizedBox(key: Key('choice-header')),
              acceptedContents: const ['Vêtements & tissus', 'Chaussures'],
              refusedContents: const [],
              contents: contents,
              otherSelected: otherSelected,
              otherCtrl: otherCtrl,
              valueCtrl: valueCtrl,
              currency: 'EUR',
              highValue: false,
              firstDate: firstDate,
              lastDate: lastDate,
              minDays: 2,
              gridSuggestions: const [],
              onAddSuggestion: (_) {},
              onDismissSuggestion: (_) {},
              highlighted: highlighted,
              attempt: attempt,
              pickCapture: pickCapture ?? () async => '/tmp/panier.png',
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> pump(WidgetTester tester, Widget w) async {
    tester.view.physicalSize = const Size(1080, 4800);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(w);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  testWidgets('affiche l\'écran « Qu\'est-ce que vous achetez ? » sans '
      'photo du colis', (tester) async {
    await pump(tester, step());

    expect(find.byKey(const Key('choice-header')), findsOneWidget);
    expect(find.text("Qu'est-ce que vous achetez ?"), findsOneWidget);
    expect(find.text('Boutique'), findsOneWidget);
    for (final name in ['Shein', 'Zara', 'Amazon', 'ASOS', 'H&M', 'Zalando']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text("Qu'y a-t-il dedans ?"), findsOneWidget);
    expect(find.byKey(const Key('shopping-value-field')), findsOneWidget);
    expect(find.text('Livraison prévue chez le voyageur'), findsOneWidget);
    expect(
      find.text('Au plus tard le mer. 16 déc., 2 jours avant le départ.'),
      findsOneWidget,
    );
    expect(find.text('Joindre une capture'), findsOneWidget);
    expect(find.text('Lien du panier (facultatif)'), findsOneWidget);
    expect(find.text("Le voyageur le verra avant d'accepter."), findsOneWidget);
    expect(find.text('Montrez-nous votre colis'), findsNothing);
  });

  testWidgets('boutique de la liste, puis « Autre » avec un nom libre', (
    tester,
  ) async {
    await pump(tester, step());

    await tap(tester, find.byKey(const Key('shopping-merchant-zara')));
    expect(controller.merchantCode, 'zara');
    expect(controller.merchantName, 'Zara');
    expect(find.byKey(const Key('shopping-merchant-name-field')), findsNothing);

    await tap(tester, find.byKey(const Key('shopping-merchant-other')));
    expect(controller.merchantCode, isNull);
    expect(controller.merchantName, isEmpty);
    await tester.enterText(
      find.byKey(const Key('shopping-merchant-name-field')),
      '  Decathlon ',
    );
    await tester.pumpAndSettle();
    expect(controller.merchantName, 'Decathlon');
  });

  testWidgets('le calendrier est limité à [aujourd\'hui, départ - délai]', (
    tester,
  ) async {
    await pump(tester, step());

    await tap(tester, find.byKey(const Key('shopping-delivery-date')));
    final dialog = tester.widget<DatePickerDialog>(
      find.byType(DatePickerDialog),
    );
    expect(dialog.firstDate, firstDate);
    expect(dialog.lastDate, lastDate);
    expect(dialog.initialDate, firstDate);

    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(controller.deliveryDate.value, DateTime(2026, 12, 15));
    expect(find.text('mar. 15 déc.'), findsOneWidget);
  });

  testWidgets('capture jointe : envoyée tout de suite, puis retirable', (
    tester,
  ) async {
    final upload = Completer<String>();
    when(() => repo.uploadBidPhoto(any())).thenAnswer((_) => upload.future);
    await pump(tester, step());

    // Envoi en cours : la roue tourne sans fin, pas de pumpAndSettle.
    final attach = find.byKey(const Key('shopping-cart-attach'));
    await tester.ensureVisible(attach);
    await tester.pumpAndSettle();
    await tester.tap(attach);
    await tester.pump();
    await tester.pump();
    verify(() => repo.uploadBidPhoto('/tmp/panier.png')).called(1);
    expect(find.text("La capture s'envoie"), findsOneWidget);
    expect(controller.captureKey, isNull);

    upload.complete('bids/sender-1/panier.jpg');
    await tester.pumpAndSettle();
    expect(find.text('Capture jointe'), findsOneWidget);
    expect(controller.captureKey, 'bids/sender-1/panier.jpg');

    await tap(tester, find.byKey(const Key('shopping-cart-remove')));
    expect(controller.captureUpload, isNull);
    expect(find.byKey(const Key('shopping-cart-attach')), findsOneWidget);
  });

  testWidgets('phrase d\'aide de la capture tant qu\'elle n\'est pas jointe', (
    tester,
  ) async {
    const hint = 'Prenez une capture de votre panier, puis joignez-la ici.';
    await pump(tester, step());
    expect(find.text(hint), findsOneWidget);
    // Au-dessus du bouton qui la joint.
    expect(
      tester.getTopLeft(find.text(hint)).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('shopping-cart-attach'))).dy,
      ),
    );

    await tap(tester, find.byKey(const Key('shopping-cart-attach')));
    expect(find.text('Capture jointe'), findsOneWidget);
    expect(find.text(hint), findsNothing);
  });

  testWidgets('aucune image choisie : rien n\'est envoyé', (tester) async {
    await pump(tester, step(pickCapture: () async => null));

    await tap(tester, find.byKey(const Key('shopping-cart-attach')));
    verifyNever(() => repo.uploadBidPhoto(any()));
  });

  testWidgets('champs signalés : boutique, valeur, date et panier', (
    tester,
  ) async {
    await pump(
      tester,
      step(
        highlighted: const {
          CreateBidField.merchant,
          CreateBidField.content,
          CreateBidField.parcelValue,
          CreateBidField.deliveryDate,
          CreateBidField.cartProof,
        },
        attempt: 1,
      ),
    );

    expect(find.text('Choisissez la boutique'), findsOneWidget);
    expect(find.text('Touchez au moins un contenu'), findsOneWidget);
    expect(find.text('Indiquez la valeur de votre commande'), findsOneWidget);
    expect(find.text('Choisissez la date de livraison prévue'), findsOneWidget);
    expect(find.text('Joignez une capture de votre panier'), findsOneWidget);
  });

  testWidgets('capture jointe mais lien invalide : le message le dit', (
    tester,
  ) async {
    await controller.attachCapture('/tmp/panier.png');
    controller.cartUrlCtrl.text = 'http://zara.com/panier';
    await pump(
      tester,
      step(highlighted: const {CreateBidField.cartProof}, attempt: 1),
    );

    expect(
      find.text('Collez un lien complet qui commence par https://'),
      findsOneWidget,
    );
  });

  testWidgets('« Autre » sans nom : le cadre est sur le champ du nom', (
    tester,
  ) async {
    controller.merchant.value = kShoppingOtherMerchant;
    await pump(
      tester,
      step(highlighted: const {CreateBidField.merchant}, attempt: 1),
    );

    expect(find.text('Écrivez le nom de la boutique'), findsOneWidget);
    expect(find.text('Choisissez la boutique'), findsNothing);
  });

  group('360 dp, sans débordement', () {
    for (final locale in [AppL10n.fr, AppL10n.en]) {
      testWidgets('${locale.languageCode} : tout rempli et tout signalé', (
        tester,
      ) async {
        await controller.attachCapture('/tmp/panier.png');
        controller.merchant.value = kShoppingOtherMerchant;
        controller.deliveryDate.value = DateTime(2026, 12, 15);
        controller.cartUrlCtrl.text = 'zara.com';
        otherSelected.value = true;
        await pump(
          tester,
          step(
            locale: locale,
            highlighted: const {
              CreateBidField.merchant,
              CreateBidField.otherContent,
              CreateBidField.parcelValue,
              CreateBidField.cartProof,
            },
            attempt: 1,
          ),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('anglais : textes traduits', (tester) async {
      await pump(tester, step(locale: AppL10n.en));
      expect(find.text('What are you buying?'), findsOneWidget);
      expect(find.text('Attach a screenshot'), findsOneWidget);
      expect(
        find.text('Take a screenshot of your cart, then attach it here.'),
        findsOneWidget,
      );
      expect(find.text('Cart link (optional)'), findsOneWidget);
      expect(
        find.text('By Wed 16 Dec at the latest, 2 days before departure.'),
        findsOneWidget,
      );
    });
  });
}
