import 'dart:async';

import 'package:dony/core/design/design_system.dart';
import 'package:dony/core/pricing/dony_pricing.dart';
import 'package:dony/core/services/analytics_service.dart';
import 'package:dony/features/matching/bloc/bid_photos_cubit.dart';
import 'package:dony/features/matching/bloc/create_bid_missing_fields.dart';
import 'package:dony/features/matching/data/repositories/bid_repository.dart';
import 'package:dony/features/shopping/data/models/shopping_merchant.dart'
    show kShoppingOtherMerchantCode;
import 'package:dony/features/shopping/domain/shopping_cart_draft.dart';
import 'package:dony/features/shopping/domain/shopping_selection.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_controller.dart';
import 'package:dony/features/shopping/presentation/shopping_purchase_step.dart';
import 'package:dony/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class _MockBidRepository extends Mock implements BidRepository {}

class _MockAnalytics extends Mock implements AnalyticsService {}

ShoppingSelectionItem _item(
  String localId, {
  String name = 'Robe midi satinée',
  double? price = 39.95,
  String url = 'https://www.zara.com/fr/fr/robe-p1.html',
}) => ShoppingSelectionItem(
  localId: localId,
  merchantKey: 'zara',
  merchantCode: 'zara',
  merchantName: 'Zara',
  name: name,
  priceAmount: price,
  priceCurrency: price == null ? null : 'EUR',
  productUrl: Uri.parse(url),
  imageSourceUrl: null,
  source: ShoppingItemSource.page,
  addedAt: DateTime(2026, 12, 14, 10),
);

/// Brouillon de « Trouver un voyageur » chez Zara, avec [items].
void _setDraft(List<ShoppingSelectionItem> items) => ShoppingCartDraftStore.set(
  ShoppingCartDraft(
    merchantKey: 'zara',
    merchantCode: 'zara',
    merchantName: 'Zara',
    items: items,
    createdAt: DateTime(2026, 12, 14, 10),
  ),
);

/// Deux articles de la sélection : une robe à 39,95 € et un sac sans prix.
final _twoItems = [
  _item('item-1'),
  _item(
    'item-2',
    name: 'Sac cabas',
    price: null,
    url: 'https://www.zara.com/fr/fr/sac-p2.html',
  ),
];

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
      repository: repo,
      analytics: analytics,
    )..online.value = true;
    contents = ValueNotifier({});
    otherSelected = ValueNotifier(false);
    otherCtrl = TextEditingController();
    valueCtrl = TextEditingController();
  });

  tearDown(() {
    ShoppingCartDraftStore.clear();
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
    expect(find.text("Le voyageur le verra avant d'accepter."), findsOneWidget);
    expect(find.text('Montrez-nous votre colis'), findsNothing);
    // Plus de lien du panier (D2) : il menait à l'accueil du site.
    expect(find.text('Lien du panier (facultatif)'), findsNothing);
    expect(find.byKey(const Key('shopping-cart-link-field')), findsNothing);
    // Sans article, la capture reste obligatoire.
    expect(find.text('Articles de votre sélection'), findsNothing);
    expect(find.textContaining('obligatoire'), findsOneWidget);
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
    // Sans article, la capture est la seule preuve possible depuis cet
    // écran : le message le dit, sans parler d'articles.
    expect(find.text('Joignez une capture de votre panier'), findsOneWidget);
    expect(
      find.text('Ajoutez au moins un article ou une capture du panier'),
      findsNothing,
    );
  });

  testWidgets('capture exigée après un refus du back : articles gardés, '
      'capture redevenue obligatoire, message dédié', (tester) async {
    _setDraft(_twoItems);
    controller
      ..applyPendingDraft()
      ..requireCapture();
    await pump(
      tester,
      step(highlighted: const {CreateBidField.cartProof}, attempt: 1),
    );

    expect(find.text('Articles de votre sélection'), findsOneWidget);
    expect(find.text('Capture du panier (facultatif)'), findsNothing);
    expect(find.textContaining('Capture de votre panier'), findsOneWidget);
    expect(find.textContaining('obligatoire'), findsOneWidget);
    expect(
      find.text('Prenez une capture de votre panier, puis joignez-la ici.'),
      findsOneWidget,
    );
    expect(
      find.text('Joignez aussi une capture de votre panier'),
      findsOneWidget,
    );
  });

  testWidgets('articles de la sélection : bloc au-dessus de la capture, '
      'capture facultative', (tester) async {
    _setDraft(_twoItems);
    controller.applyPendingDraft();
    await pump(tester, step());

    expect(find.text('Articles de votre sélection'), findsOneWidget);
    expect(find.text('Robe midi satinée'), findsOneWidget);
    expect(find.text('Sac cabas'), findsOneWidget);
    expect(find.text(formatPriceIn(39.95, 'EUR')), findsOneWidget);
    expect(find.text('Prix non lu'), findsOneWidget);
    expect(find.text('Capture du panier (facultatif)'), findsOneWidget);
    expect(find.textContaining('obligatoire'), findsNothing);
    // Au-dessus de la capture du panier.
    expect(
      tester.getTopLeft(find.text('Articles de votre sélection')).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('shopping-cart-attach'))).dy,
      ),
    );
  });

  testWidgets('retirer un article : il quitte la demande ; le dernier '
      'retiré, la capture redevient obligatoire', (tester) async {
    _setDraft(_twoItems);
    controller.applyPendingDraft();
    await pump(tester, step());

    await tap(tester, find.byKey(const Key('shopping-request-remove-item-1')));
    expect(controller.items.value.map((i) => i.localId), ['item-2']);
    expect(find.text('Robe midi satinée'), findsNothing);

    await tap(tester, find.byKey(const Key('shopping-request-remove-item-2')));
    expect(controller.items.value, isEmpty);
    expect(find.text('Articles de votre sélection'), findsNothing);
    expect(find.textContaining('Capture de votre panier'), findsOneWidget);
    expect(find.textContaining('obligatoire'), findsOneWidget);
  });

  testWidgets('photos des articles en cours d\'envoi : le cadre le dit', (
    tester,
  ) async {
    _setDraft([_item('item-1')]);
    controller.applyPendingDraft();
    await pump(
      tester,
      step(highlighted: const {CreateBidField.itemImagesUploading}, attempt: 1),
    );

    expect(find.text("Les photos des articles s'envoient"), findsOneWidget);
  });

  testWidgets('« Autre » sans nom : le cadre est sur le champ du nom', (
    tester,
  ) async {
    controller.merchant.value = kShoppingOtherMerchantCode;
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
        _setDraft([
          ..._twoItems,
          _item(
            'item-3',
            name:
                'Ensemble pantalon large taille haute et veste '
                'croisée en lin mélangé, coupe ample, édition limitée',
            price: 99999.99,
            url: 'https://www.zara.com/fr/fr/ensemble-p3.html',
          ),
        ]);
        controller.applyPendingDraft();
        await controller.attachCapture('/tmp/panier.png');
        controller.merchant.value = kShoppingOtherMerchantCode;
        controller.deliveryDate.value = DateTime(2026, 12, 15);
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
              CreateBidField.itemImagesUploading,
            },
            attempt: 1,
          ),
        );
        expect(tester.takeException(), isNull);
        // « Retirer » tient sur une ligne, à sa taille normale.
        final remove = find.byKey(const Key('shopping-request-remove-item-1'));
        expect(tester.getSize(remove).height, lessThan(56));
      });
    }

    testWidgets('anglais : bloc des articles traduit', (tester) async {
      _setDraft(_twoItems);
      controller.applyPendingDraft();
      await pump(tester, step(locale: AppL10n.en));
      expect(find.text('Items from your selection'), findsOneWidget);
      expect(find.text('Cart screenshot (optional)'), findsOneWidget);
    });

    testWidgets('anglais : capture exigée après un refus du back', (
      tester,
    ) async {
      _setDraft(_twoItems);
      controller
        ..applyPendingDraft()
        ..requireCapture();
      await pump(
        tester,
        step(
          locale: AppL10n.en,
          highlighted: const {CreateBidField.cartProof},
          attempt: 1,
        ),
      );
      expect(
        find.text('Please also attach a screenshot of your cart'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('anglais : textes traduits', (tester) async {
      await pump(tester, step(locale: AppL10n.en));
      expect(find.text('What are you buying?'), findsOneWidget);
      expect(find.text('Attach a screenshot'), findsOneWidget);
      expect(
        find.text('Take a screenshot of your cart, then attach it here.'),
        findsOneWidget,
      );
      expect(find.text('Cart link (optional)'), findsNothing);
      expect(
        find.text('By Wed 16 Dec at the latest, 2 days before departure.'),
        findsOneWidget,
      );
    });
  });
}
